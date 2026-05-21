proc datasets library=work kill nolist;
quit;

/* Import data */
FILENAME REFFILE '/home/u64510871/diabetes_kaggle_dirty.csv';

PROC IMPORT DATAFILE=REFFILE
	DBMS=CSV
	OUT=WORK.IMPORT;
	GETNAMES=YES;
RUN;

PROC CONTENTS DATA=WORK.IMPORT;RUN;


%web_open_table(WORK.IMPORT);



/* Basic Overview */

PROC CONTENTS DATA=WORK.IMPORT; RUN;
PROC PRINT DATA=WORK.IMPORT (OBS=10); RUN;

/* DIABETES EDA - DATA EXPLORATION TASK */

/* STEP 1: Basic Summary Statistics */
PROC MEANS DATA=WORK.IMPORT 
    N NMISS MEAN STD MIN MAX MEDIAN;
    VAR age bmi HbA1c_level blood_glucose_level 
        hypertension heart_disease diabetes;
    TITLE "Summary Statistics - Numerical Variables";
RUN;

/* STEP 2: Count Missing Values per Column */
PROC MEANS DATA=WORK.IMPORT NMISS;
    VAR age bmi HbA1c_level blood_glucose_level 
        hypertension heart_disease diabetes;
    TITLE "Missing Values Count";
RUN;

/* STEP 3: Frequency for Categorical Variables */
PROC FREQ DATA=WORK.IMPORT;
    TABLES gender smoking_history diabetes 
           hypertension heart_disease / MISSING;
    TITLE "Frequency - Categorical Variables";
RUN;

/* STEP 4: Check Duplicates */
PROC SORT DATA=WORK.IMPORT OUT=WORK.SORTED NODUPKEY 
    DUPOUT=WORK.DUPLICATES;
    BY age gender bmi HbA1c_level blood_glucose_level 
       hypertension heart_disease smoking_history diabetes;
RUN;

PROC SQL;
    SELECT COUNT(*) AS Total_Duplicates
    FROM WORK.DUPLICATES;
    TITLE "Total Duplicate Rows";
QUIT;

/* STEP 5: Target Variable Distribution */
PROC FREQ DATA=WORK.IMPORT;
    TABLES diabetes / OUT=WORK.TARGET_DIST;
    TITLE "Target Variable Distribution (diabetes)";
RUN;

/* VISUALIZATIONS - 8 Charts */


ODS GRAPHICS ON;

/* CHART 1: Target Variable Distribution - Bar Chart */
PROC SGPLOT DATA=WORK.IMPORT;
    VBAR diabetes / FILLATTRS=(COLOR=STEELBLUE) 
                    DATALABEL;
    TITLE "Chart 1: Diabetes Distribution (Target Variable)";
    XAXIS LABEL="Diabetes (0=No, 1=Yes)";
    YAXIS LABEL="Count";
RUN;

/* CHART 2: Age Distribution - Histogram */
PROC SGPLOT DATA=WORK.IMPORT;
    HISTOGRAM age / FILLATTRS=(COLOR=CORNFLOWERBLUE) 
                    BINWIDTH=5;
    DENSITY age;
    TITLE "Chart 2: Age Distribution";
    XAXIS LABEL="Age";
    YAXIS LABEL="Frequency";
RUN;

/* CHART 3: BMI Distribution - Histogram */
PROC SGPLOT DATA=WORK.IMPORT;
    HISTOGRAM bmi / FILLATTRS=(COLOR=MEDIUMSEAGREEN) 
                    BINWIDTH=2;
    DENSITY bmi;
    TITLE "Chart 3: BMI Distribution";
    XAXIS LABEL="BMI";
    YAXIS LABEL="Frequency";
RUN;

/* CHART 4: Blood Glucose by Diabetes - Box Plot */
PROC SGPLOT DATA=WORK.IMPORT;
    VBOX blood_glucose_level / CATEGORY=diabetes
                                FILLATTRS=(COLOR=SALMON);
    TITLE "Chart 4: Blood Glucose Level by Diabetes Status";
    XAXIS LABEL="Diabetes (0=No, 1=Yes)";
    YAXIS LABEL="Blood Glucose Level";
RUN;

/* CHART 5: HbA1c Level by Diabetes - Box Plot */
PROC SGPLOT DATA=WORK.IMPORT;
    VBOX HbA1c_level / CATEGORY=diabetes
                       FILLATTRS=(COLOR=MEDIUMPURPLE);
    TITLE "Chart 5: HbA1c Level by Diabetes Status";
    XAXIS LABEL="Diabetes (0=No, 1=Yes)";
    YAXIS LABEL="HbA1c Level";
RUN;

/* CHART 6: Gender Distribution - Bar Chart */
PROC SGPLOT DATA=WORK.IMPORT;
    VBAR gender / GROUP=diabetes 
                  GROUPDISPLAY=CLUSTER
                  DATALABEL;
    TITLE "Chart 6: Diabetes by Gender";
    XAXIS LABEL="Gender";
    YAXIS LABEL="Count";
RUN;

/* CHART 7: Smoking History vs Diabetes - Bar Chart */
PROC SGPLOT DATA=WORK.IMPORT;
    VBAR smoking_history / GROUP=diabetes
                           GROUPDISPLAY=CLUSTER;
    TITLE "Chart 7: Diabetes by Smoking History";
    XAXIS LABEL="Smoking History";
    YAXIS LABEL="Count";
RUN;

/* CHART 8: Age vs Blood Glucose - Scatter Plot */
PROC SGPLOT DATA=WORK.IMPORT;
    SCATTER X=age Y=blood_glucose_level / 
            GROUP=diabetes
            MARKERATTRS=(SIZE=3);
    TITLE "Chart 8: Age vs Blood Glucose by Diabetes Status";
    XAXIS LABEL="Age";
    YAXIS LABEL="Blood Glucose Level";
RUN;

ODS GRAPHICS OFF;

/* CHART 9: Correlation Matrix */
PROC CORR DATA=WORK.IMPORT 
    PLOTS=MATRIX(HISTOGRAM);
    VAR age bmi HbA1c_level blood_glucose_level 
        hypertension heart_disease diabetes;
    TITLE "Correlation Between Numerical Variables";
RUN;

/* CHART 10: BMI by Diabetes - Box Plot */
PROC SGPLOT DATA=WORK.IMPORT;
    VBOX bmi / CATEGORY=diabetes
               FILLATTRS=(COLOR=CORNFLOWERBLUE);
    TITLE "Chart 9: BMI Distribution by Diabetes Status";
    XAXIS LABEL="Diabetes (0=No, 1=Yes)";
    YAXIS LABEL="BMI";
RUN;

/* Age Groups Analysis */
DATA WORK.IMPORT_AGED;
    SET WORK.IMPORT;
    IF age < 30 THEN age_group = "Young    ";
    ELSE IF age < 50 THEN age_group = "Middle   ";
    ELSE IF age < 70 THEN age_group = "Senior   ";
    ELSE age_group = "Elderly  ";
RUN;

PROC SGPLOT DATA=WORK.IMPORT_AGED;
    VBAR age_group / GROUP=diabetes
                     GROUPDISPLAY=CLUSTER
                     DATALABEL;
    TITLE "Chart 10: Diabetes Rate by Age Group";
    XAXIS LABEL="Age Group";
    YAXIS LABEL="Count";
RUN;

/* Outlier Detection  */
PROC MEANS DATA=WORK.IMPORT P1 P5 P95 P99;
    VAR age bmi blood_glucose_level HbA1c_level;
    TITLE "Outlier Check - Percentiles";
RUN;
/*________________________________________________________________*/

/*			CLEANING			*/

/* =========================================================
   1. REMOVE DUPLICATES
   ========================================================= */
PROC SORT DATA=WORK.IMPORT 
          OUT=WORK.CLEANED_NO_DUPS 
          NODUPKEY 
          DUPOUT=WORK.DUPS;
    BY age gender bmi HbA1c_level blood_glucose_level
       hypertension heart_disease smoking_history diabetes;
RUN;

/* =========================================================
   2. FIX INVALID RAW VALUES
   Note: Values like "27.32 kg/m2" for bmi and "N/A" for 
   blood_glucose are automatically converted to missing (.) 
   by SAS during import - no extra step needed
   ========================================================= */

/* =========================================================
   3. TRAIN-TEST SPLIT (80% Train / 20% Test)
   ========================================================= */
DATA WORK.TRAIN WORK.TEST;
    SET WORK.CLEANED_NO_DUPS;
    IF RANUNI(123) <= 0.8 THEN OUTPUT WORK.TRAIN;
    ELSE OUTPUT WORK.TEST;
RUN;

/* =========================================================
   4. CALCULATE IMPUTATION VALUES FROM TRAIN ONLY
   (Prevents data leakage from test set)
   ========================================================= */
PROC MEANS DATA=WORK.TRAIN NOPRINT;
    VAR age bmi HbA1c_level blood_glucose_level;
    OUTPUT OUT=WORK.TRAIN_MEANS 
        MEAN= m_age m_bmi m_hba1c m_glucose;
RUN;

/* Get Mode for Gender */
PROC FREQ DATA=WORK.TRAIN ORDER=FREQ NOPRINT;
    TABLES gender / OUT=WORK.MODE_GENDER(KEEP=gender COUNT);
RUN;

/* Get Mode for Smoking History */
PROC FREQ DATA=WORK.TRAIN ORDER=FREQ NOPRINT;
    TABLES smoking_history / OUT=WORK.MODE_SMOKE(KEEP=smoking_history COUNT);
RUN;

/* Store Modes in Macro Variables */
DATA _NULL_; 
    SET WORK.MODE_GENDER(OBS=1); 
    CALL SYMPUTX('gender_mode', gender); 
RUN;

DATA _NULL_; 
    SET WORK.MODE_SMOKE(OBS=1); 
    CALL SYMPUTX('smoke_mode', smoking_history); 
RUN;

/* =========================================================
   5. IMPUTATION + STANDARDIZATION
   Macro applied to both Train and Test sets
   ========================================================= */
%MACRO clean_data(input=, output=);
DATA &output.;
    IF _N_=1 THEN SET WORK.TRAIN_MEANS;
    SET &input.;

    /* Impute missing numerical values with Train mean */
    IF missing(age)                 THEN age = m_age;
    IF missing(bmi)                 THEN bmi = m_bmi;
    IF missing(HbA1c_level)         THEN HbA1c_level = m_hba1c;
    IF missing(blood_glucose_level) THEN blood_glucose_level = m_glucose;

    /* Remove biologically impossible age values */
    IF age <= 0 OR age > 120 THEN age = m_age;

    /* Remove impossible BMI values */
    IF bmi <= 0 OR bmi > 80 THEN bmi = m_bmi;

    /* Remove impossible blood glucose values */
    IF blood_glucose_level <= 0 OR blood_glucose_level > 500 
        THEN blood_glucose_level = m_glucose;

    /* Standardize Gender - handle variations and fill missing with mode */
    gender = PROPCASE(STRIP(gender));
    IF gender NOT IN ("Male","Female") OR MISSING(gender)
        THEN gender = "&gender_mode.";

    /* Standardize Smoking History - lowercase and fill missing with mode */
    smoking_history = LOWCASE(STRIP(smoking_history));
    IF MISSING(smoking_history) OR smoking_history = "no info"
        THEN smoking_history = "&smoke_mode.";
    IF smoking_history = "never smoked"
        THEN smoking_history = "never";

    /* Drop temporary imputation variables */
    DROP m_age m_bmi m_hba1c m_glucose _TYPE_ _FREQ_;
RUN;
%MEND;
%clean_data(input=WORK.TRAIN, output=WORK.TRAIN_FINAL);
%clean_data(input=WORK.TEST,  output=WORK.TEST_FINAL);

/* =========================================================
   6. BEFORE VS AFTER VERIFICATION
   ========================================================= */
TITLE "BEFORE Cleaning - Missing Values";
PROC MEANS DATA=WORK.IMPORT NMISS;
    VAR age bmi HbA1c_level blood_glucose_level;
RUN;

TITLE "AFTER Cleaning - Missing Values (Train)";
PROC MEANS DATA=WORK.TRAIN_FINAL NMISS N;
    VAR age bmi HbA1c_level blood_glucose_level;
RUN;

TITLE "AFTER Cleaning - Category Standardization";
PROC FREQ DATA=WORK.TRAIN_FINAL;
    TABLES gender smoking_history;
RUN;

/* Summary: Row counts at each stage */
PROC SQL;
    SELECT "Original"         AS Stage, COUNT(*) AS Rows 
        FROM WORK.IMPORT
    UNION ALL
    SELECT "After Duplicates" AS Stage, COUNT(*) AS Rows 
        FROM WORK.CLEANED_NO_DUPS
    UNION ALL
    SELECT "Train Set"        AS Stage, COUNT(*) AS Rows 
        FROM WORK.TRAIN_FINAL
    UNION ALL
    SELECT "Test Set"         AS Stage, COUNT(*) AS Rows 
        FROM WORK.TEST_FINAL;
    TITLE "Row Count: Before vs After Cleaning";
QUIT;

/* Before vs After Missing Values - Bar Chart */
ODS GRAPHICS ON;

DATA WORK.BEFORE_AFTER;
    INPUT Stage $ Variable $ Missing_Count;
    DATALINES;
Before age 8199
Before bmi 8280
Before HbA1c 8096
Before glucose 8306
After age 0
After bmi 0
After HbA1c 0
After glucose 0
;
RUN;

PROC SGPLOT DATA=WORK.BEFORE_AFTER;
    VBAR Variable / GROUP=Stage 
                    GROUPDISPLAY=CLUSTER
                    RESPONSE=Missing_Count
                    DATALABEL;
    TITLE "Before vs After Cleaning - Missing Values";
    XAXIS LABEL="Variable";
    YAXIS LABEL="Missing Count";
RUN;

ODS GRAPHICS OFF;
/*===================================================*/
/*			VISUALIZATIONS				*/
/*===================================================*/
/* Row Count at Each Cleaning Stage */
ODS GRAPHICS ON;

DATA WORK.ROW_COUNTS;
    INPUT Stage $ Rows;
    DATALINES;
Original 102000
After_Duplicates 96357
Train_Set 77413
Test_Set 18944
;
RUN;

PROC SGPLOT DATA=WORK.ROW_COUNTS;
    VBAR Stage / RESPONSE=Rows
                 FILLATTRS=(COLOR=STEELBLUE)
                 DATALABEL;
    TITLE "Dataset Size at Each Cleaning Stage";
    XAXIS LABEL="Stage";
    YAXIS LABEL="Number of Rows";
RUN;

ODS GRAPHICS OFF;


/* Gender Distribution Before vs After Cleaning */
ODS GRAPHICS ON;

DATA WORK.GENDER_CLEAN;
    INPUT Stage $ Gender $ Count;
    DATALINES;
Before Female 59742
Before Male 42240
Before Other 18
After Female 45267
After Male 32146
After Other 0
;
RUN;

PROC SGPLOT DATA=WORK.GENDER_CLEAN;
    VBAR Gender / GROUP=Stage
                  GROUPDISPLAY=CLUSTER
                  RESPONSE=Count
                  DATALABEL;
    TITLE "Gender Distribution Before vs After Cleaning";
    XAXIS LABEL="Gender";
    YAXIS LABEL="Count";
RUN;

ODS GRAPHICS OFF;



/* =========================================================
   FEATURE ENGINEERING
   ========================================================= */

%MACRO create_features(input=, output=);

DATA &output.;
    SET &input.;

    /* =====================================================
       1. BMI CATEGORY
       ===================================================== */
    LENGTH bmi_cat $15;
    IF bmi < 18.5 THEN bmi_cat = "Underweight";
    ELSE IF bmi < 25 THEN bmi_cat = "Normal";
    ELSE IF bmi < 30 THEN bmi_cat = "Overweight";
    ELSE bmi_cat = "Obese";

    /* =====================================================
       2. AGE RISK GROUP
       ===================================================== */
    LENGTH age_risk $10;
    IF age < 30 THEN age_risk = "Low";
    ELSE IF age < 50 THEN age_risk = "Medium";
    ELSE age_risk = "High";

    /* =====================================================
       3. HbA1c HIGH FLAG
       ===================================================== */
    IF HbA1c_level >= 6.5 THEN high_hba1c = 1;
    ELSE high_hba1c = 0;

    /* =====================================================
       5. HEALTH RISK SCORE (Chronic Diseases)
       ===================================================== */
    health_risk = hypertension + heart_disease;

    /* =====================================================
       6. SMOKING RISK (Binary)
       ===================================================== */
    IF smoking_history IN ("current","ever") THEN smoke_risk = 1;
    ELSE smoke_risk = 0;

RUN;

%MEND;

/* Apply on Train & Test */
%create_features(input=WORK.TRAIN_FINAL, output=WORK.TRAIN_FE);
%create_features(input=WORK.TEST_FINAL,  output=WORK.TEST_FE);


/* =========================================================
   ENCODING - Convert Categorical to Numeric
   ========================================================= */
%MACRO encode_data(input=, output=);
DATA &output.;
    SET &input.;

    /* Gender Encoding */
    IF gender = "Female" THEN gender_n = 0;
    ELSE gender_n = 1;

    /* Smoking History Encoding */
    IF smoking_history = "never"            THEN smoking_n = 0;
    ELSE IF smoking_history = "former"      THEN smoking_n = 1;
    ELSE IF smoking_history = "ever"        THEN smoking_n = 2;
    ELSE IF smoking_history = "not current" THEN smoking_n = 3;
    ELSE IF smoking_history = "current"     THEN smoking_n = 4;
    ELSE smoking_n = 0;

    /* BMI Category Encoding */
    IF bmi_cat = "Underweight"     THEN bmi_cat_n = 1;
    ELSE IF bmi_cat = "Normal"     THEN bmi_cat_n = 2;
    ELSE IF bmi_cat = "Overweight" THEN bmi_cat_n = 3;
    ELSE bmi_cat_n = 4;

    /* Age Risk Encoding */
    IF age_risk = "Low"         THEN age_risk_n = 1;
    ELSE IF age_risk = "Medium" THEN age_risk_n = 2;
    ELSE age_risk_n = 3;

    /* Drop original categorical columns */
    DROP gender smoking_history bmi_cat age_risk;

RUN;
%MEND;

%encode_data(input=WORK.TRAIN_FE, output=WORK.TRAIN_FE);
%encode_data(input=WORK.TEST_FE,  output=WORK.TEST_FE);


/* =========================================================
   SCALING - Normalize Numerical Variables
   ========================================================= */

/* Save BEFORE Scaling dataset */
DATA WORK.BEFORE_SCALING;
    SET WORK.TRAIN_FE;
RUN;

/* Calculate Mean and Std from Train only */
PROC MEANS DATA=WORK.TRAIN_FE NOPRINT;
    VAR age bmi HbA1c_level blood_glucose_level;
    OUTPUT OUT=WORK.SCALE_PARAMS
        MEAN= m_age m_bmi m_hba1c m_glucose
        STD=  s_age s_bmi s_hba1c s_glucose;
RUN;

/* Apply Z-score Scaling on Train and Test */
%MACRO scale_data(input=, output=);
DATA &output.;
    IF _N_=1 THEN SET WORK.SCALE_PARAMS;
    SET &input.;

    /* Z-score = (value - mean) / std */
    age_scaled     = (age - m_age)               / s_age;
    bmi_scaled     = (bmi - m_bmi)               / s_bmi;
    HbA1c_scaled   = (HbA1c_level - m_hba1c)     / s_hba1c;
    glucose_scaled = (blood_glucose_level - m_glucose) / s_glucose;

    DROP age bmi HbA1c_level blood_glucose_level
         m_age m_bmi m_hba1c m_glucose
         s_age s_bmi s_hba1c s_glucose
         _TYPE_ _FREQ_;
RUN;
%MEND;

%scale_data(input=WORK.TRAIN_FE, output=WORK.AFTER_SCALING);
%scale_data(input=WORK.TRAIN_FE, output=WORK.TRAIN_READY);
%scale_data(input=WORK.TEST_FE,  output=WORK.TEST_READY);


/* =========================================================
   SCALING VERIFICATION - Before vs After
   ========================================================= */
TITLE "BEFORE Scaling - Statistics";
PROC MEANS DATA=WORK.BEFORE_SCALING MEAN STD MIN MAX;
    VAR age bmi HbA1c_level blood_glucose_level;
RUN;

TITLE "AFTER Scaling - Statistics";
PROC MEANS DATA=WORK.AFTER_SCALING MEAN STD MIN MAX;
    VAR age_scaled bmi_scaled HbA1c_scaled glucose_scaled;
RUN;

PROC CONTENTS DATA=WORK.TRAIN_READY; RUN;


/* BASIC CHECKS */
PROC CONTENTS DATA=WORK.TRAIN_READY; RUN;
PROC FREQ DATA=WORK.TRAIN_READY; TABLES diabetes; RUN;



/*
  WHY LOGISTIC REGRESSION WAS SELECTED :

  - Problem Type: Binary classification (diabetes = 0/1), which is a natural fit for Logistic Regression.
  - Interpretability: Logistic Regression provides interpretable coefficients and odds ratios,
    which are essential for medical and clinical decision-making.
  - Probabilistic Output: The model outputs predicted probabilities (risk scores), not just class
    labels, enabling threshold-based decisions in healthcare settings.
  - Proper Evaluation: The model is trained on TRAIN_READY and evaluated on a held-out TEST_READY
    set (no data leakage), with performance assessed using Recall, F1-score, and ROC-AUC.
*/


/* 1. TRAIN LOGISTIC REGRESSION MODEL */

PROC LOGISTIC DATA=WORK.TRAIN_READY DESCENDING;

    CLASS
        gender_n
        smoking_n
        bmi_cat_n
        age_risk_n
        hypertension
        heart_disease
        smoke_risk
        / PARAM=REF;

    MODEL diabetes =
        age_scaled
        bmi_scaled
        HbA1c_scaled
        glucose_scaled
        health_risk
        / RSQUARE LACKFIT EXPB;   /* EXPB outputs Odds Ratios */

    OUTPUT OUT=WORK.TRAIN_SCORED P=P_diabetes1;

    TITLE "Logistic Regression Model - Training";
RUN;


/* 2. SCORE TEST SET USING TRAINED MODEL */

PROC LOGISTIC DATA=WORK.TRAIN_READY DESCENDING
              OUTMODEL=WORK.LOGIT_MODEL;

    CLASS
        gender_n
        smoking_n
        bmi_cat_n
        age_risk_n
        hypertension
        heart_disease
        smoke_risk
        / PARAM=REF;

    MODEL diabetes =
        age_scaled
        bmi_scaled
        HbA1c_scaled
        glucose_scaled
        health_risk;
RUN;

PROC LOGISTIC INMODEL=WORK.LOGIT_MODEL;
    SCORE DATA=WORK.TEST_READY OUT=WORK.TEST_SCORED;
RUN;


/*==========================================================
  3. CONFUSION MATRIX (TEST SET)
==========================================================*/
PROC FREQ DATA=WORK.TEST_SCORED;
    TABLES diabetes * F_diabetes / NOCOL NOROW NOPERCENT OUT=WORK.CONF_MAT;
    TITLE "Confusion Matrix - Test Set";
RUN;

/* 3A. CALCULATE RECALL, PRECISION, F1-SCORE (TEST SET) */
DATA WORK.METRICS;
    SET WORK.CONF_MAT END=last;
    RETAIN TP FP FN TN;

    IF diabetes=1 AND F_diabetes=1 THEN TP=COUNT;
    IF diabetes=0 AND F_diabetes=1 THEN FP=COUNT;
    IF diabetes=1 AND F_diabetes=0 THEN FN=COUNT;
    IF diabetes=0 AND F_diabetes=0 THEN TN=COUNT;

    IF last THEN DO;
        IF FP = . THEN FP = 0;
        IF FN = . THEN FN = 0;

        Precision = TP / (TP + FP);
        Recall    = TP / (TP + FN);
        F1_Score  = 2 * Precision * Recall / (Precision + Recall);
        OUTPUT;
    END;

    KEEP TP FP FN TN Precision Recall F1_Score;
RUN;
PROC PRINT DATA=WORK.METRICS LABEL;
    LABEL
        Precision = "Precision"
        Recall    = "Recall (Sensitivity)"
        F1_Score  = "F1 Score";
    TITLE "Model Performance Metrics - Test Set";
RUN;


/* 3B. VISUALIZATION - CONFUSION MATRIX BAR CHART */
ODS GRAPHICS ON;

PROC SGPLOT DATA=WORK.CONF_MAT;
    VBAR F_diabetes / RESPONSE=COUNT GROUP=diabetes GROUPDISPLAY=CLUSTER;
    TITLE "Confusion Matrix Visualization";
    XAXIS LABEL="Predicted Class";
    YAXIS LABEL="Count";
RUN;

ODS GRAPHICS OFF;


/* 4. ROC CURVE & AUC (TEST SET) */
ODS GRAPHICS ON;

PROC LOGISTIC DATA=WORK.TEST_SCORED PLOTS=ROC;
    MODEL diabetes(EVENT='1') = P_1 / NOFIT;
    TITLE "ROC Curve & AUC - Logistic Regression";
RUN;

ODS GRAPHICS OFF;


/*
  5. FINAL NOTES

 - Model provides interpretable odds ratios
 - Evaluation focuses on ROC-AUC (imbalanced target)
 - Output P_diabetes1 = probability of diabetes
 - Suitable for medical decision support
*/