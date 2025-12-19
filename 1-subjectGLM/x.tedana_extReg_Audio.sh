#!/bin/sh

parent_dir="" 
version="v2"

# Prepping data to run tedana with external regressors
for subject in sub-01
do

for session in ses-01
do

if [ ! -f ${parent_dir}/derivatives/${subject}/ses-01/anat/CSF_mask_p5.nii.gz ]
then
  ## Prepare CSF regressor
  # Create CSF mask from fsl_anat segmentation output
  fslmaths ${parent_dir}/derivatives/${subject}/ses-01/anat/T1_fast_pve_0.nii.gz -thr 0.5 -bin ${parent_dir}/derivatives/${subject}/ses-01/anat/CSF_mask_p5.nii.gz
fi

for task in AUDIO
do

if [ ${task} == "AUDIO" ]; 
then
  declare -a run_list=("run1 run2 run3 run4")
else
  declare -a run_list=("run1 run2")
fi

for run in ${run_list[@]} 
do

if [ ! -f ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/CSF_meanTS_${run}.txt ]
then
  # Transform to functional space
  ./x.PreProc_Transform_lin.sh ${parent_dir}/derivatives/${subject}/ses-01/anat/CSF_mask_p5 \
    ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.bet/${subject}_AudioRun1-SBREF_1_dc_bet_ero \
    ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${subject}_${session}_${task}_anat2func \
    ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm \
    anat2func

  # Find mean timeseries within CSF mask
  fslmeants -i "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.tedana_${run}/desc-optcom_bold.nii.gz" \
    -o "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/CSF_meanTS_${run}.txt" \
    -m "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/CSF_mask_p5_anat2func.nii.gz"
fi

## Combine CSF, motion, and task into .tsv file
CSF=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/CSF_meanTS_${run}.txt
motion=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.mc/${subject}_${session}_${task}_${run}_rm10_dc_1_mc_demean.1D
motionDeriv=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.mc/${subject}_${session}_${task}_${run}_rm10_dc_1_mc_deriv_demean.1D
task1=${parent_dir}/task_regressors_Pilot2/task_regressors_v2/ShoulderPilotScaledDemean_HRFconv_AuditoryOnly

# Concatenate by column and add column headers
paste ${motion} ${motionDeriv} ${CSF} ${task1}.txt > ${parent_dir}/derivatives/${subject}/${session}/func/${task}/${subject}_${task}_${run}_extReg.txt
awk -v OFS='\t' '{ $1=$1; print }' ${parent_dir}/derivatives/${subject}/${session}/func/${task}/${subject}_${task}_${run}_extReg.txt \
  > ${parent_dir}/derivatives/${subject}/${session}/func/${task}/${subject}_${task}_${run}_extRegNohdr.tsv
awk 'BEGIN {print "Mot_X\tMot_Y\tMot_Z\tMot_Pitch\tMot_Roll\tMot_Yaw\tMot_d1_X\tMot_d1_Y\tMot_d1_Z\tMot_d1_Pitch\tMot_d1_Roll\tMot_d1_Yaw\tCSF\tSignal"} {print $0}' ${parent_dir}/derivatives/${subject}/${session}/func/${task}/${subject}_${task}_${run}_extRegNohdr.tsv \
  > ${parent_dir}/derivatives/${subject}/${session}/func/${task}/${subject}_${task}_${run}_extReg.tsv

# remove temporary files
rm ${parent_dir}/derivatives/${subject}/${session}/func/${task}/${subject}_${task}_${run}_extReg.txt
rm ${parent_dir}/derivatives/${subject}/${session}/func/${task}/${subject}_${task}_${run}_extRegNohdr.tsv

## Re-run tedana
tedana -d "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.betmask/${subject}_${session}_${task}_${run}_rm10_dc_1_mc_brain.nii.gz" \
  "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.betmask/${subject}_${session}_${task}_${run}_rm10_dc_2_mc_brain.nii.gz" \
  "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.betmask/${subject}_${session}_${task}_${run}_rm10_dc_3_mc_brain.nii.gz" \
  -e 13.4 39.5 65.6 \
  --overwrite \
  --out-dir "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.tedana_${run}_auto_${version}" \
  --tree "${parent_dir}/demo_external_regressors_motion_task_models.json" \
  --external "${parent_dir}/derivatives/${subject}/${session}/func/${task}/${subject}_${task}_${run}_extReg.tsv" \
  --mix "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.tedana_${run}/desc-ICA_mixing.tsv" \
  --mask "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.bet/${subject}_AudioRun1-SBREF_1_dc_bet_mask_ero.nii.gz"

done
done
done
done
