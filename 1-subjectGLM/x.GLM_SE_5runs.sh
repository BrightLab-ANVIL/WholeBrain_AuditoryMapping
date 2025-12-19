#!/bin/bash
# Created by Michelle Medina 8/18/2025
#This script uses pre-processed brain fMRI data and and creates a general linear model using AFNI.
#It takes 5 runs of the same task with unequal lengths as input

#Check if the inputs are correct
if [ $# -ne 22 ]
then
  echo "Insufficient inputs"
  echo "Input 1 should be the fMRI data you want to model for run 1"
  echo "Input 2 should be the demeaned motion parameters for run 1"
  echo "Input 3 should be the demeaned motion derivative parameters for run 1"
  echo "Input 4 should be the fMRI data you want to model for run 2"
  echo "Input 5 should be the demeaned motion parameters for run 2"
  echo "Input 6 should be the demeaned motion derivative parameters for run 2"
  echo "Input 7 should be the fMRI data you want to model for run 3"
  echo "Input 8 should be the demeaned motion parameters for run 3"
  echo "Input 9 should be the demeaned motion derivative parameters for run 3"
  echo "Input 10 should be the fMRI data you want to model for run 4"
  echo "Input 11 should be the demeaned motion parameters for run 4"
  echo "Input 12 should be the demeaned motion derivative parameters for run 4"
  echo "Input 13 should be the fMRI data you want to model for run 5"
  echo "Input 14 should be the demeaned motion parameters for run 5"
  echo "Input 15 should be the demeaned motion derivative parameters for run 5"
  echo "Input 16 should be the demeaned motor stimulus regressor (all runs concatenated)"
  echo "Input 17 should be the subject ID"
  echo "Input 18 should be the output directory"
  echo "Input 19 should be the mask"
  echo "Input 20 should be the number of volumes in ses-01 runs"
  echo "Input 21 should be the number of volumes in ses-02 run"
  echo "Input 22 should be the end-tidal CO2 regressor (all runs concatentated)"
  exit
fi

input_file1="${1}"
motion_file1="${2}"
motion_deriv_file1="${3}"
input_file2="${4}"
motion_file2="${5}"
motion_deriv_file2="${6}"
input_file3="${7}"
motion_file3="${8}"
motion_deriv_file3="${9}"
input_file4="${10}"
motion_file4="${11}"
motion_deriv_file4="${12}"
input_file5="${13}"
motion_file5="${14}"
motion_deriv_file5="${15}"
stim_file="${16}"
sub_ID="${17}"
output_dir="${18}"
mask="${19}"
vol1="${20}"
vol2="${21}"
CO2_file="${22}"
base_reg=14

#If output directory is not present, make it
if [ ! -d ${output_dir} ]
then
  mkdir ${output_dir}
fi

if [ ! -f "${output_dir}/${sub_ID}_errts.nii.gz" ]
then

  #Make temporary directory for concatenated inputs
  mkdir ${output_dir}/tmp
  tmp="${output_dir}/tmp"

  if [ ! -f ${tmp}/mot0_5runs.1D ]
  then
    # concatenate motion files
    cat "${motion_file1}" "${motion_file2}" "${motion_file3}" "${motion_file4}" "${motion_file5}" >> ${tmp}/motAll_5runs.1D
    cat "${motion_deriv_file1}" "${motion_deriv_file2}" "${motion_deriv_file3}" "${motion_deriv_file4}" "${motion_deriv_file5}" >> ${tmp}/motDerivAll_5runs.1D
    for i in $(eval echo "{0..5}")
    do
      1dcat ${tmp}/motAll_5runs.1D[${i}] >> ${tmp}/mot${i}_5runs.1D
      1dcat ${tmp}/motDerivAll_5runs.1D[${i}] >> ${tmp}/mot${i}_deriv_5runs.1D
    done

  fi

  # Create design matrix using 3dDeconvolve
  # Add the correct number of rejected ICA components to GLM
  run3dDeconvolve="3dDeconvolve -input ${input_file1} ${input_file2} ${input_file3} ${input_file4} ${input_file5} -local_times -polort 4 -num_stimts ${base_reg}"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 1 "${tmp}/mot0_5runs.1D" -stim_label 1 MotionRx"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 2 "${tmp}/mot1_5runs.1D" -stim_label 2 MotionRy"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 3 "${tmp}/mot2_5runs.1D" -stim_label 3 MotionRz"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 4 "${tmp}/mot3_5runs.1D" -stim_label 4 MotionTx"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 5 "${tmp}/mot4_5runs.1D" -stim_label 5 MotionTy"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 6 "${tmp}/mot5_5runs.1D" -stim_label 6 MotionTz"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 7 "${tmp}/mot0_deriv_5runs.1D" -stim_label 7 MotionRx_d1"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 8 "${tmp}/mot1_deriv_5runs.1D" -stim_label 8 MotionRy_d1"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 9 "${tmp}/mot2_deriv_5runs.1D" -stim_label 9 MotionRz_d1"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 10 "${tmp}/mot3_deriv_5runs.1D" -stim_label 10 MotionTx_d1"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 11 "${tmp}/mot4_deriv_5runs.1D" -stim_label 11 MotionTy_d1"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 12 "${tmp}/mot5_deriv_5runs.1D" -stim_label 12 MotionTz_d1"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 13 "${CO2_file}" -stim_label 13 CO2"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 14 "${stim_file}" -stim_label 14 AudioStim"

  run3dDeconvolve="${run3dDeconvolve} -x1D ${output_dir}/"${sub_ID}_matrix.1D" -x1D_stop" #save matrix but don't run analysis

  eval ${run3dDeconvolve}

  # Run GLM using 3dREMLfit
  3dREMLfit -input "${input_file1} ${input_file2} ${input_file3} ${input_file4} ${input_file5}" \
    -matrix ${output_dir}/"${sub_ID}_matrix.1D" \
    -mask ${mask} -tout -rout \
    -Rbeta ${output_dir}/"${sub_ID}_bcoef.nii.gz" \
    -Rbuck ${output_dir}/"${sub_ID}_bucket.nii.gz" \
    -Rfitts ${output_dir}/"${sub_ID}_fitts.nii.gz" \
    -Rerrts ${output_dir}/"${sub_ID}_errts.nii.gz"

  #Delete temporary directory
  rm -r ${tmp}

  #EXTRA FROM NEHA => -gltsym 'SYM: +MotorStim +MotorDeriv' MotorComb \ -Rglt ${output_dir}/"${sub_ID}_glt.nii.gz" \
else
  echo "** ALREADY RUN: subject=${sub_ID} **"
fi