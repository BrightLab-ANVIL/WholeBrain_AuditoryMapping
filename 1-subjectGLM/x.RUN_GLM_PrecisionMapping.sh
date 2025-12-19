#!/bin/sh

parent_dir="" 
run_num=1
ses_num=1 # Number of sessions used for GLM
version="concat_sm" 
mod=SE #Choose between the following modles: ICA, SE

#######################################
# Choose analysis options below (1=run)
#######################################
DO_RejICA_edit=0
DO_SPC_func2func=0
DO_GLM_REML_ICA_concat_Xruns=0
DO_GLM_SE_concat_Xruns=0
DO_extract=0
DO_func2stand=0

################################
################################
################################

for subject in sub-01
do

echo "*********************"
echo "Processing ${subject}"
echo "*********************"

for session in ses-02
do

echo "*********************"
echo "Processing ${session}"
echo "*********************"

for model in ConsOrth
do

echo "*********************"
echo "Processing ${model}"
echo "*********************"

########### START TASK LOOP ######################################
for task in AUDIO 
do

echo "*********************"
echo "Processing ${task}"
echo "*********************"

if [[ ${session} == "ses-02" || ${session} == "ses-03" ]];
then
  declare -a run_list=("run1 run2 run3 run4")
else
  declare -a run_list=("run1")
fi

for run in ${run_list[@]} 
do

echo "*********************"
echo "Processing ${run}"
echo "*********************"

if [ "${DO_RejICA_edit}" -eq 1 ]

then
  echo "****************************"
  echo "Running Rejected ICA editted to include run number on file name"
  echo "****************************"

  ica_mix=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.tedana_${run}_auto_v2/desc-ICA_mixing.tsv
  motion=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.mc/${subject}_${session}_${task}_${run}_rm10_dc_1_mc_demean 
  motion_deriv=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.mc/${subject}_${session}_${task}_${run}_rm10_dc_1_mc_deriv_demean 
  Legendre_degree=4
  output_dir=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_ICA_${model}_${version}
  run_num=${run}
  prefix=auto #auto, man (based on whether the components were classified manually or using automatic external reg tree)
  if [[ "$prefix" == "auto" ]]; then
    metrics=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.tedana_${run}_auto_v2/desc-tedana_metrics.tsv
  elif [[ "$prefix" == "man" ]]; then
    metrics=${parent_dir}/derivatives/manualClassification/${subject}_${task}_${run}_manual_classification.tsv
  fi
  CO2=${parent_dir}/phys_outputs/${subject}_${session}_${task}_${run}_CO2_HRFconv_trimmed
  task1=${parent_dir}/task_regressors_Pilot2/task_regressors_v2/ShoulderPilotScaledDemean_HRFconv_AuditoryOnly

  # Optional 12th input
  CSF=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/CSF_meanTS_${run}
  
  ./x.PreProc_RejectedICA_edit.sh ${ica_mix} ${metrics} ${CO2} ${motion} ${motion_deriv} ${Legendre_degree} ${output_dir} ${model} ${task1} ${run_num} ${prefix} #${CSF} 

fi

done # end run loop
done # end task loop


if [ "${DO_SPC_func2func}" -eq 1 ]

then
  echo "****************************"
  echo "Transforming ses-01 to ses-02 functional space"
  echo "****************************"

  # CONVERT SPC_ME OF SES-01 TO SES-02 FUNC SPACE
  ## FUNC2FUNC registration FOR ses-01 to ses-02
  if [ ! -f ${parent_dir}/derivatives/${subject}/ses-01/func/AUDIO/output.SPC/${subject}_ses-01_AUDIO_run1_sm_brain_SPC_func2funcSes02.nii.gz ]
    then
      # combine func2anat ses-01 w/ anat2func ses-02 --> func ses-01 to func ses-02
      convert_xfm -omat ${parent_dir}/derivatives/${subject}/ses-01/func/AUDIO/output.reg_2mm/${subject}_ses-01_AUDIO_func2funcSes02.mat \
        -concat ${parent_dir}/derivatives/${subject}/${session}/func/AUDIO/output.reg_2mm/${subject}_${session}_AUDIO_anat2func.mat \
        ${parent_dir}/derivatives/${subject}/ses-01/func/AUDIO/output.reg_2mm/${subject}_ses-01_AUDIO_func2anat.mat
  
      # convert ses-01 func to ses-02 func space
      ./x.PreProc_Transform_lin.sh "${parent_dir}/derivatives/${subject}/ses-01/func/AUDIO/output.SPC/${subject}_ses-01_AUDIO_run1_sm_brain_SPC" \
        "${parent_dir}/derivatives/${subject}/${session}/func/AUDIO/output.bet/${subject}_AudioRun1-SBREF_1_dc_bet_mask_ero" \
        "${parent_dir}/derivatives/${subject}/ses-01/func/AUDIO/output.reg_2mm/${subject}_ses-01_AUDIO_func2funcSes02" \
        "${parent_dir}/derivatives/${subject}/ses-01/func/AUDIO/output.SPC" \
        func2funcSes02
  fi

  # CONVERT SPC_SE OF SES-01 TO SES-02 FUNC SPACE
  ## FUNC2FUNC registration FOR ses-01 to ses-02
  if [ ! -f ${parent_dir}/derivatives/${subject}/ses-01/func/AUDIO/output.SPC_SE/${subject}_ses-01_AUDIO_run1_sm_brain_SPC_func2funcSes02.nii.gz ]
    then
      # combine func2anat ses-01 w/ anat2func ses-02 --> func ses-01 to func ses-02
      convert_xfm -omat ${parent_dir}/derivatives/${subject}/ses-01/func/AUDIO/output.reg_2mm/${subject}_ses-01_AUDIO_func2funcSes02.mat \
        -concat ${parent_dir}/derivatives/${subject}/${session}/func/AUDIO/output.reg_2mm/${subject}_${session}_AUDIO_anat2func.mat \
        ${parent_dir}/derivatives/${subject}/ses-01/func/AUDIO/output.reg_2mm/${subject}_ses-01_AUDIO_func2anat.mat
  
      # convert ses-02 func to ses-01 func space
      ./x.PreProc_Transform_lin.sh "${parent_dir}/derivatives/${subject}/ses-01/func/AUDIO/output.SPC_SE/${subject}_ses-01_AUDIO_run1_sm_brain_SPC" \
        "${parent_dir}/derivatives/${subject}/${session}/func/AUDIO/output.bet/${subject}_AudioRun1-SBREF_1_dc_bet_mask_ero" \
        "${parent_dir}/derivatives/${subject}/ses-01/func/AUDIO/output.reg_2mm/${subject}_ses-01_AUDIO_func2funcSes02" \
        "${parent_dir}/derivatives/${subject}/ses-01/func/AUDIO/output.SPC_SE" \
        func2funcSes02
  fi
fi

if [ "${DO_GLM_REML_ICA_concat_Xruns}" -eq 1 ]

then
  echo "****************************"
  echo "Running Subject-level GLM for ME-ICA data"
  echo "****************************"

  task1=AUDIO
  # Input file 1 is from Session 1
  input_file1=${parent_dir}/derivatives/${subject}/ses-01/func/${task1}/output.SPC/${subject}_ses-01_${task1}_run1_sm_brain_SPC_func2funcSes02.nii.gz
  motion_file1=${parent_dir}/derivatives/${subject}/ses-01/func/${task1}/output.mc/${subject}_ses-01_${task1}_run1_rm10_dc_1_mc_demean.1D
  motion_deriv_file1=${parent_dir}/derivatives/${subject}/ses-01/func/${task1}/output.mc/${subject}_ses-01_${task1}_run1_rm10_dc_1_mc_deriv_demean.1D
  
  # Input files 2-5 are from precision mapping session (Session 2)
  input_file2=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.SPC/${subject}_${session}_${task1}_run1_sm_brain_SPC.nii.gz
  motion_file2=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run1_rm10_dc_1_mc_demean.1D
  motion_deriv_file2=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run1_rm10_dc_1_mc_deriv_demean.1D
  input_file3=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.SPC/${subject}_${session}_${task1}_run2_sm_brain_SPC.nii.gz
  motion_file3=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run2_rm10_dc_1_mc_demean.1D
  motion_deriv_file3=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run2_rm10_dc_1_mc_deriv_demean.1D
  input_file4=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.SPC/${subject}_${session}_${task1}_run3_sm_brain_SPC.nii.gz
  motion_file4=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run3_rm10_dc_1_mc_demean.1D
  motion_deriv_file4=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run3_rm10_dc_1_mc_deriv_demean.1D
  input_file5=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.SPC/${subject}_${session}_${task1}_run4_sm_brain_SPC.nii.gz
  motion_file5=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run4_rm10_dc_1_mc_demean.1D
  motion_deriv_file5=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run4_rm10_dc_1_mc_deriv_demean.1D
  
  sub_ID=${subject}_AUDIO
  output_dir=${parent_dir}/derivatives/${subject}/${session}/func/AUDIO/output.GLM_ICA_${model}_${version}
  mask=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.bet/${subject}_AudioRun1-SBREF_1_dc_bet_mask_ero.nii.gz
  
  prefix=auto 
  rejComp_file1=${parent_dir}/derivatives/${subject}/ses-01/func/${task1}/output.GLM_ICA_ConsOrth_concat4runs_sm_1ses/${prefix}_rejected_forGLM_run1.1D
      rej_rowcol=`1d_tool.py -show_rows_cols -infile ${rejComp_file1} -verb 0` # find no of rows and cols in rejected comp file
      arr=($rej_rowcol)
  num_ica1=${arr[0]} # number of rejected ICA components in file 1

  rejComp_file2=${parent_dir}/derivatives/${subject}/${session}/func/${task2}/output.GLM_ICA_ConsOrth_concat4runs_sm_1ses/${prefix}_rejected_forGLM_run1.1D
    rej_rowcol=`1d_tool.py -show_rows_cols -infile ${rejComp_file2} -verb 0` # find no of rows and cols in rejected comp file
    arr=($rej_rowcol)
  num_ica2=${arr[0]} # number of rejected ICA components in file 2
  rejComp_file3=${parent_dir}/derivatives/${subject}/${session}/func/${task2}/output.GLM_ICA_ConsOrth_concat4runs_sm_1ses/${prefix}_rejected_forGLM_run2.1D
    rej_rowcol=`1d_tool.py -show_rows_cols -infile ${rejComp_file3} -verb 0` # find no of rows and cols in rejected comp file
    arr=($rej_rowcol)
  num_ica3=${arr[0]} # number of rejected ICA components in file 3

  rejComp_file4=${parent_dir}/derivatives/${subject}/${session}/func/${task3}/output.GLM_ICA_ConsOrth_concat4runs_sm_1ses/${prefix}_rejected_forGLM_run3.1D
    rej_rowcol=`1d_tool.py -show_rows_cols -infile ${rejComp_file4} -verb 0` # find no of rows and cols in rejected comp file
    arr=($rej_rowcol)
  num_ica4=${arr[0]} # number of rejected ICA components in file 4
  rejComp_file5=${parent_dir}/derivatives/${subject}/${session}/func/${task3}/output.GLM_ICA_ConsOrth_concat4runs_sm_1ses/${prefix}_rejected_forGLM_run4.1D
    rej_rowcol=`1d_tool.py -show_rows_cols -infile ${rejComp_file5} -verb 0` # find no of rows and cols in rejected comp file
    arr=($rej_rowcol)
  num_ica5=${arr[0]} # number of rejected ICA components in file 5

  stim_file=${parent_dir}/task_regressors_concatAllData/AudioOnly_ScaledDemean_HRFconv_concat_${run_num}runs.txt
  
  ## CHANGE based on subject/task
  vol1=240
  vol2=240
  vol3=240
  
  ## If ONLY including data from precision mapping session:
  if [[ "$ses_num" == "1" ]]; then
    echo "******************************************"
    echo "Running GLM using data from just 1 session"
    echo "******************************************"
    if [ ${run_num} == "4" ]; then
      CO2_file=${parent_dir}/phys_outputs/${subject}_CO2_HRFconv_trimmed_concat2345_dm_${run_num}runs.txt

      ./x.GLM_REML_ICA_ShoulderPilot_4runs.sh ${input_file2} ${motion_file2} ${motion_deriv_file2} ${input_file3} ${motion_file3} ${motion_deriv_file3} \
      ${input_file4} ${motion_file4} ${motion_deriv_file4} ${input_file5} ${motion_file5} ${motion_deriv_file5} \
      ${stim_file} ${sub_ID} ${output_dir} ${mask} ${rejComp_file2} ${num_ica2} ${rejComp_file3} ${num_ica3} \
      ${rejComp_file4} ${num_ica4} ${rejComp_file5} ${num_ica5} ${vol1} ${CO2_file}

    elif [ ${run_num} == "3" ]; then
      CO2_file=${parent_dir}/phys_outputs/${subject}_CO2_HRFconv_trimmed_concat234_dm_${run_num}runs.txt

      ./x.GLM_REML_ICA_ShoulderPilot_3runs.sh ${input_file2} ${motion_file2} ${motion_deriv_file2} ${input_file3} ${motion_file3} ${motion_deriv_file3} ${input_file4} ${motion_file4} ${motion_deriv_file4} ${stim_file} ${sub_ID} ${output_dir} ${mask} \
      ${rejComp_file2} ${num_ica2} ${rejComp_file3} ${num_ica3} ${rejComp_file4} ${num_ica4}  ${vol1} ${vol2} ${vol3} ${CO2_file} 
    
    elif [ ${run_num} == "2" ]; then
      CO2_file=${parent_dir}/phys_outputs/${subject}_CO2_HRFconv_trimmed_concat23_dm_${run_num}runs.txt

      ./x.GLM_REML_ICA_ShoulderPilot_2runs.sh ${input_file2} ${motion_file2} ${motion_deriv_file2} ${input_file3} ${motion_file3} ${motion_deriv_file3} ${stim_file} ${sub_ID} ${output_dir} ${mask} \
      ${rejComp_file2} ${num_ica2} ${rejComp_file3} ${num_ica3}  ${vol1} ${CO2_file}
    fi

## If including data from Session 1 and precision mapping session (Session 2):
  elif [[ "$ses_num" == "2" ]]; then 
    echo "************************************************"
    echo "Running GLM using data from 2 different sessions"
    echo "************************************************"
    if [ ${run_num} == "5" ]; then
      CO2_file=${parent_dir}/phys_outputs/${subject}_CO2_HRFconv_trimmed_concatAll_dm_${run_num}runs.txt

      ./x.GLM_REML_ICA_ShoulderPilot_5runs.sh ${input_file1} ${motion_file1} ${motion_deriv_file1} ${input_file2} ${motion_file2} ${motion_deriv_file2} ${input_file3} ${motion_file3} ${motion_deriv_file3} \
      ${input_file4} ${motion_file4} ${motion_deriv_file4} ${input_file5} ${motion_file5} ${motion_deriv_file5} \
      ${stim_file} ${sub_ID} ${output_dir} ${mask} ${rejComp_file1} ${num_ica1} ${rejComp_file2} ${num_ica2} ${rejComp_file3} ${num_ica3} \
      ${rejComp_file4} ${num_ica4} ${rejComp_file5} ${num_ica5} \
      ${vol1} ${vol2} ${CO2_file}
    
    elif [ ${run_num} == "4" ]; then
      CO2_file=${parent_dir}/phys_outputs/${subject}_CO2_HRFconv_trimmed_concat1234_dm_${run_num}runs.txt

      ./x.GLM_REML_ICA_ShoulderPilot_4runs.sh ${input_file1} ${motion_file1} ${motion_deriv_file1} ${input_file2} ${motion_file2} ${motion_deriv_file2} ${input_file3} ${motion_file3} ${motion_deriv_file3} \
      ${input_file4} ${motion_file4} ${motion_deriv_file4} \
      ${stim_file} ${sub_ID} ${output_dir} ${mask} ${rejComp_file1} ${num_ica1} ${rejComp_file2} ${num_ica2} ${rejComp_file3} ${num_ica3} \
      ${rejComp_file4} ${num_ica4} ${vol1} ${CO2_file}

    elif [ ${run_num} == "3" ]; then
      CO2_file=${parent_dir}/phys_outputs/${subject}_CO2_HRFconv_trimmed_concat123_dm_${run_num}runs.txt

      ./x.GLM_REML_ICA_ShoulderPilot_3runs.sh ${input_file1} ${motion_file1} ${motion_deriv_file1} ${input_file2} ${motion_file2} ${motion_deriv_file2} ${input_file3} ${motion_file3} ${motion_deriv_file3} ${stim_file} ${sub_ID} ${output_dir} ${mask} \
      ${rejComp_file1} ${num_ica1} ${rejComp_file2} ${num_ica2} ${rejComp_file3} ${num_ica3} ${vol1} ${vol2} ${vol3} ${CO2_file} 
      
    elif [ ${run_num} == "2" ]; then
      CO2_file=${parent_dir}/phys_outputs/${subject}_CO2_HRFconv_trimmed_concat12_dm_${run_num}runs.txt

      ./x.GLM_REML_ICA_ShoulderPilot_2runs.sh ${input_file1} ${motion_file1} ${motion_deriv_file1} ${input_file2} ${motion_file2} ${motion_deriv_file2} ${stim_file} ${sub_ID} ${output_dir} ${mask} \
      ${rejComp_file1} ${num_ica1} ${rejComp_file2} ${num_ica2} ${vol1} ${CO2_file}

    elif [ ${run_num} == "1" ]; then
      ses=ses-01
      CO2_file=${parent_dir}/phys_outputs/${subject}_${ses}_${task}_${run}_CO2_HRFconv_trimmed.txt
      task1_file=${parent_dir}/task_regressors_Pilot2/task_regressors_v2/ShoulderPilotScaledDemean_HRFconv_AuditoryOnly.txt

      ./x.GLM_REML_ICA_ShoulderPilot_1run.sh ${input_file1} ${motion_file1} ${motion_deriv_file1} ${CO2_file} ${rejComp_file1} ${num_ica1} ${sub_ID} ${output_dir} ${mask} ${task1_file}
    fi  
  fi

fi

if [ "${DO_GLM_SE_concat_Xruns}" -eq 1 ]

then
  echo "****************************"
  echo "Running Subject-level GLM for SE data"
  echo "****************************"

  task1=AUDIO

  # Input file 1 is from Session 1
  input_file1=${parent_dir}/derivatives/${subject}/ses-01/func/${task1}/output.SPC_SE/${subject}_ses-01_${task1}_run1_sm_brain_SPC_func2funcSes02.nii.gz
  motion_file1=${parent_dir}/derivatives/${subject}/ses-01/func/${task1}/output.mc/${subject}_ses-01_${task1}_run1_rm10_dc_1_mc_demean.1D
  motion_deriv_file1=${parent_dir}/derivatives/${subject}/ses-01/func/${task1}/output.mc/${subject}_ses-01_${task1}_run1_rm10_dc_1_mc_deriv_demean.1D
  
  # Input files 2-5 are from precision mapping session (Session 2)
  input_file2=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.SPC_SE/${subject}_${session}_${task1}_run1_sm_brain_SPC.nii.gz
  motion_file2=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run1_rm10_dc_1_mc_demean.1D
  motion_deriv_file2=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run1_rm10_dc_1_mc_deriv_demean.1D
  input_file3=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.SPC_SE/${subject}_${session}_${task1}_run2_sm_brain_SPC.nii.gz
  motion_file3=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run2_rm10_dc_1_mc_demean.1D
  motion_deriv_file3=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run2_rm10_dc_1_mc_deriv_demean.1D
  input_file4=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.SPC_SE/${subject}_${session}_${task1}_run3_sm_brain_SPC.nii.gz
  motion_file4=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run3_rm10_dc_1_mc_demean.1D
  motion_deriv_file4=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run3_rm10_dc_1_mc_deriv_demean.1D
  input_file5=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.SPC_SE/${subject}_${session}_${task1}_run4_sm_brain_SPC.nii.gz
  motion_file5=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run4_rm10_dc_1_mc_demean.1D
  motion_deriv_file5=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.mc/${subject}_${session}_${task1}_run4_rm10_dc_1_mc_deriv_demean.1D
  
  sub_ID=${subject}_AUDIO
  output_dir=${parent_dir}/derivatives/${subject}/${session}/func/AUDIO/output.GLM_SE_${version}
  mask=${parent_dir}/derivatives/${subject}/${session}/func/${task1}/output.bet/${subject}_AudioRun1-SBREF_1_dc_bet_mask_ero.nii.gz
  
  stim_file=${parent_dir}/task_regressors_concatAllData/AudioOnly_ScaledDemean_HRFconv_concat_${run_num}runs.txt
  
  ## CHANGE based on subject/task
  vol1=240
  vol2=240
  vol3=240

  ## If ONLY including data from precision mapping session:
  if [[ "$ses_num" == "1" ]]; then
    echo "******************************************"
    echo "Running GLM using data from just 1 session"
    echo "******************************************"
    if [ ${run_num} == "4" ]; then
      CO2_file=${parent_dir}/phys_outputs/${subject}_CO2_HRFconv_trimmed_concat2345_dm_${run_num}runs.txt

      ./x.GLM_SE_ShoulderPilot_4runs.sh ${input_file2} ${motion_file2} ${motion_deriv_file2} ${input_file3} ${motion_file3} ${motion_deriv_file3} \
      ${input_file4} ${motion_file4} ${motion_deriv_file4} ${input_file5} ${motion_file5} ${motion_deriv_file5}  \
      ${stim_file} ${sub_ID} ${output_dir} ${mask} ${vol1} ${CO2_file}

    elif [ ${run_num} == "3" ]; then
      CO2_file=${parent_dir}/phys_outputs/${subject}_CO2_HRFconv_trimmed_concat234_dm_${run_num}runs.txt

      ./x.GLM_SE_ShoulderPilot_3runs.sh ${input_file2} ${motion_file2} ${motion_deriv_file2} ${input_file3} ${motion_file3} ${motion_deriv_file3} ${input_file4} ${motion_file4} ${motion_deriv_file4}  ${stim_file} ${sub_ID} ${output_dir} ${mask} \
      ${vol1} ${vol2} ${vol3} ${CO2_file} 
    
    elif [ ${run_num} == "2" ]; then
      CO2_file=${parent_dir}/phys_outputs/${subject}_CO2_HRFconv_trimmed_concat23_dm_${run_num}runs.txt

      ./x.GLM_SE_ShoulderPilot_2runs.sh ${input_file2} ${motion_file2} ${motion_deriv_file2} ${input_file3} ${motion_file3} ${motion_deriv_file3} ${stim_file} ${sub_ID} ${output_dir} ${mask} \
      ${vol1} ${CO2_file}

    elif [ ${run_num} == "1" ]; then
      # ses=ses-01
      task1_file=${parent_dir}/task_regressors_Pilot2/task_regressors_v2/ShoulderPilotScaledDemean_HRFconv_AuditoryOnly.txt
      if [ ${session} == "ses-01" ]; then
        CO2_file=${parent_dir}/phys_outputs/${subject}_${session}_${task}_run1_CO2_HRFconv_trimmed.txt
        ./x.GLM_SE_ShoulderPilot_1run.sh ${input_file1} ${motion_file1} ${motion_deriv_file1} ${CO2_file} ${sub_ID} ${output_dir} ${mask} ${task1_file}
      else
        CO2_file=${parent_dir}/phys_outputs/${subject}_${session}_${task}_run1_CO2_HRFconv_trimmed.txt
        ./x.GLM_SE_ShoulderPilot_1run.sh ${input_file2} ${motion_file2} ${motion_deriv_file2} ${CO2_file} ${sub_ID} ${output_dir} ${mask} ${task1_file}
      fi

    fi

  ## If including data from Session 1 and precision mapping session (Session 2):
  elif [[ "$ses_num" == "2" ]]; then 
    echo "************************************************"
    echo "Running GLM using data from 2 different sessions"
    echo "************************************************"

    if [ ${run_num} == "5" ]; then
      CO2_file=${parent_dir}/phys_outputs/${subject}_CO2_HRFconv_trimmed_concatAll_dm_${run_num}runs.txt

      ./x.GLM_SE_ShoulderPilot_5runs.sh ${input_file1} ${motion_file1} ${motion_deriv_file1} ${input_file2} ${motion_file2} ${motion_deriv_file2} ${input_file3} ${motion_file3} ${motion_deriv_file3} \
      ${input_file4} ${motion_file4} ${motion_deriv_file4} ${input_file5} ${motion_file5} ${motion_deriv_file5} \
      ${stim_file} ${sub_ID} ${output_dir} ${mask} \
      ${vol1} ${vol2} ${CO2_file}
    
    elif [ ${run_num} == "4" ]; then
      CO2_file=${parent_dir}/phys_outputs/${subject}_CO2_HRFconv_trimmed_concat1234_dm_${run_num}runs.txt

      ./x.GLM_SE_ShoulderPilot_4runs.sh ${input_file1} ${motion_file1} ${motion_deriv_file1} ${input_file2} ${motion_file2} ${motion_deriv_file2} ${input_file3} ${motion_file3} ${motion_deriv_file3} \
      ${input_file4} ${motion_file4} ${motion_deriv_file4} \
      ${stim_file} ${sub_ID} ${output_dir} ${mask} ${vol1} ${CO2_file}

    elif [ ${run_num} == "3" ]; then
      CO2_file=${parent_dir}/phys_outputs/${subject}_CO2_HRFconv_trimmed_concat123_dm_${run_num}runs.txt

      ./x.GLM_SE_ShoulderPilot_3runs.sh ${input_file1} ${motion_file1} ${motion_deriv_file1} ${input_file2} ${motion_file2} ${motion_deriv_file2} ${input_file3} ${motion_file3} ${motion_deriv_file3} ${stim_file} ${sub_ID} ${output_dir} ${mask} \
      ${vol1} ${vol2} ${vol3} ${CO2_file} 
    
    elif [ ${run_num} == "2" ]; then
      CO2_file=${parent_dir}/phys_outputs/${subject}_CO2_HRFconv_trimmed_concat12_dm_${run_num}runs.txt

      ./x.GLM_SE_ShoulderPilot_2runs.sh ${input_file1} ${motion_file1} ${motion_deriv_file1} ${input_file2} ${motion_file2} ${motion_deriv_file2} ${stim_file} ${sub_ID} ${output_dir} ${mask} \
      ${vol1} ${CO2_file}

    elif [ ${run_num} == "1" ]; then
      ses=ses-01
      if [ ${session} == "ses-01" ]; then
        CO2_file=${parent_dir}/phys_outputs/${subject}_${ses}_${task}_run1_CO2_HRFconv_trimmed.txt
      else
        CO2_file=${parent_dir}/phys_outputs/${subject}_${session}_${task}_${run}_CO2_HRFconv_trimmed.txt
      fi
      task1_file=${parent_dir}/task_regressors_Pilot2/task_regressors_v2/ShoulderPilotScaledDemean_HRFconv_AuditoryOnly.txt

      ./x.GLM_SE_ShoulderPilot_1run.sh ${input_file1} ${motion_file1} ${motion_deriv_file1} ${CO2_file} ${sub_ID} ${output_dir} ${mask} ${task1_file}
    fi
  fi
fi

###################################
########## Extract ##############
###################################
if [ "${DO_extract}" -eq 1 ]

then
  echo "****************************"
  echo "Running Extract"
  echo "****************************"

  # ########## FIRST CHECK AND CONFIRM THAT THE BCOEF AND TSTAT ORDER IN THE BUCKET DATASET ARE CORRECT 
  # open bucket set data in AFNI or 3Dinfo -verb focusing on just beta coeffs for the task regressors

  if [ ${mod} == "ICA" ]; then
    # extract bcoef from bucket (for each task regressors)
      3dbucket -prefix "${parent_dir}/derivatives/${subject}/${session}/func/AUDIO/output.GLM_ICA_${model}_${version}/${subject}_AUDIO_TaskReg_bcoef.nii.gz" \
      "${parent_dir}/derivatives/${subject}/${session}/func/AUDIO/output.GLM_ICA_${model}_${version}/${subject}_AUDIO_bucket.nii.gz"[41]

      # extract tstat from bucket
      3dbucket -prefix "${parent_dir}/derivatives/${subject}/${session}/func/AUDIO/output.GLM_ICA_${model}_${version}/${subject}_AUDIO_TaskReg_tstat.nii.gz" \
      "${parent_dir}/derivatives/${subject}/${session}/func/AUDIO/output.GLM_ICA_${model}_${version}/${subject}_AUDIO_bucket.nii.gz"[42]

  elif [ ${mod} == "SE" ]; then
    # extract bcoef from bucket (for each task regressors)
    3dbucket -prefix "${parent_dir}/derivatives/${subject}/${session}/func/AUDIO/output.GLM_SE_${version}/${subject}_AUDIO_TaskReg_bcoef.nii.gz" \
    "${parent_dir}/derivatives/${subject}/${session}/func/AUDIO/output.GLM_SE_${version}/${subject}_AUDIO_bucket.nii.gz"[41]

    # extract tstat from bucket
    3dbucket -prefix "${parent_dir}/derivatives/${subject}/${session}/func/AUDIO/output.GLM_SE_${version}/${subject}_AUDIO_TaskReg_tstat.nii.gz" \
    "${parent_dir}/derivatives/${subject}/${session}/func/AUDIO/output.GLM_SE_${version}/${subject}_AUDIO_bucket.nii.gz"[42]

  fi
else
  echo "*******************************"
  echo "Not running Extract"
  echo "*******************************"
fi

if [ "${DO_func2stand}" -eq 1 ]

then
  echo "****************************"
  echo "Transforming maps to standard space"
  echo "****************************"

  mask="masks/MNI152_T1_2mm_brain"

  for stat in bcoef tstat
    do
      if [ ${mod} == "ICA" ]; then
        ./x.PreProc_Transform_nonlin.sh "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_ICA_${model}_${version}/${subject}_${task}_TaskReg_${stat}" \
        "${mask}" \
        "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${subject}_${session}_${task}_func2stand_warp" \
        "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_ICA_${model}_${version}" \
          func2stand
      elif [ ${mod} == "SE" ]; then
          ./x.PreProc_Transform_nonlin.sh "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_SE_${version}/${subject}_${task}_TaskReg_${stat}" \
        "${mask}" \
        "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${subject}_${session}_${task}_func2stand_warp" \
        "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_SE_${version}" \
          func2stand
      fi
  done
else
  echo "*******************************"
  echo "Not running func2stand"
  echo "*******************************"
fi

done
done
done
