#!/bin/sh

parent_dir="" 
version="" 

#######################################
# Choose analysis options below (1=run)
#######################################
DO_RejICA_edit=1
DO_GLM_REML=1
DO_extract=1

################################
################################
################################

for subject in sub-04
do

echo "*********************"
echo "Processing ${subject}"
echo "*********************"

########### START TASK LOOP ######################################
for task in AUDIO 
do

echo "*********************"
echo "Processing ${task}"
echo "*********************"

for session in ses-01
do

echo "*********************"
echo "Processing ${session}"
echo "*********************"

for model in ConsOrth
do

echo "*********************"
echo "Processing ${model}"
echo "*********************"

if [ ${task} == "AUDIO" ]; 
then
  declare -a run_list=("run1")
else
  declare -a run_list=("run1 run2")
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

if [ "${DO_GLM_REML}" -eq 1 ]

then
  echo "****************************"
  echo "Running Subject-level GLM"
  echo "****************************"

  input_file=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.SPC/${subject}_${session}_${task}_${run}_sm_brain_SPC.nii.gz
  motion_file=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.mc/${subject}_${session}_${task}_${run}_rm10_dc_1_mc_demean.1D
  motion_deriv_file=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.mc/${subject}_${session}_${task}_${run}_rm10_dc_1_mc_deriv_demean.1D
  prefix=auto 
  rejComp_file=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_ICA_${model}_${version}/${prefix}_rejected_forGLM_${run}.1D
    rej_rowcol=`1d_tool.py -show_rows_cols -infile ${rejComp_file} -verb 0` # find no of rows and cols in rejected comp file
    arr=($rej_rowcol)
  num_ica=${arr[0]} # number of rejected ICA components in file
  sub_ID=${subject}_${task}
  output_dir=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_ICA_${model}_${version}
  mask=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.bet/${subject}_AudioRun1-SBREF_1_dc_bet_mask_ero.nii.gz
  CO2_file=${parent_dir}/phys_outputs/${subject}_${session}_${task}_${run}_CO2_HRFconv_trimmed.txt
  task1_file=${parent_dir}/task_regressors_Pilot2/task_regressors_v2/ShoulderPilotScaledDemean_HRFconv_AuditoryOnly.txt

  # GLM can take an additional file if needed (e.g. CSF regressor)
  CSF_file=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/CSF_meanTS_${run}.txt

  ./x.GLM_REML_ICA_1run.sh ${input_file} ${motion_file} ${motion_deriv_file} ${CO2_file} ${rejComp_file} ${num_ica} ${sub_ID} ${output_dir} ${mask} ${task1_file} #${CSF_file}

fi

###################################
########## Extract ##############
###################################
if [ "${DO_extract}" -eq 1 ]

then
  echo "****************************"
  echo "Running Extract"
  echo "****************************"

  # ########## FIRST CHECK AND CONFIRM THAT THE BCOEF AND TSTAT ORDER IN THE BUCKET DATASET ARE CORRECT (e.g. full model: 41 is for coeffs and 42 is for tstat in unsmoothed/unconcat data; 38 and 39 for smoothed/concat)
  # open bucket set data in AFNI or 3Dinfo -verb focusing on just beta coeffs for the task regressors

  # extract bcoef from bucket
   3dbucket -prefix "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_ICA_${model}_${version}/${subject}_${task}_TaskReg_bcoef.nii.gz" \
    "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_ICA_${model}_${version}/${subject}_${task}_bucket.nii.gz"[41]

    # extract tstat from bucket
    3dbucket -prefix "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_ICA_${model}_${version}/${subject}_${task}_TaskReg_tstat.nii.gz" \
    "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_ICA_${model}_${version}/${subject}_${task}_bucket.nii.gz"[42]


else
  echo "*******************************"
  echo "Not running Extract"
  echo "*******************************"
fi

done #run loop
done #model loop
done #session loop
done #task loop
done #subject loop
