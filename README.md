# WholeBrain_AuditoryMapping
Analysis code to accompany Whole-Brain Auditory Mapping paper

## 1. Subject-level GLM

- x.tedana_extReg_Audio.sh: Script to create the required inputs and run tedana with automatic classification using external regressors

- demo_external_regressors_motion_task_models.json: Tedana automatic classification decision tree (included as part of tedana v24.0.2)

- x.RUN_GLM_PrecisionMapping: Example script to run the functions below
  - x.PreProc_RejectedICA_edit.sh: Function to prepare the rejected ICA components considering task-correlation and with orthogonalization

  - x.GLM_REML_ICA_{X}runs.sh: Function to run subject-level GLM including motion, motion derivatives, CO2, task regressor, and rejected ICA components for X concatenated runs
 
  - x.GLM_SE_{X}runs.sh: Function to run subject-level GLM including motion, motion derivatives, CO2, and task regressor for X concatenated runs

## 2. Group-level Analysis

## 3. Precision Mapping Analysis
