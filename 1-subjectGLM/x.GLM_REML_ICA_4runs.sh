#!/bin/bash
# Created by Michelle Medina 7/3/2025
#This script uses pre-processed brain fMRI data and and creates a general linear model using AFNI.
#It takes 4 runs of the same task with equal lengths as input and uses ME-ICA rejected components

#Check if the inputs are correct
if [ $# -ne 26 ]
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
  echo "Input 13 should be the demeaned motor stimulus regressor (all runs concatenated)"
  echo "Input 14 should be the subject ID"
  echo "Input 15 should be the output directory"
  echo "Input 16 should be the mask"
  echo "Input 17 should be the rejected ICA components for run 1"
  echo "Input 18 should be the number of rejected ICA components for run 1"
  echo "Input 19 should be the rejected ICA components for run 2"
  echo "Input 20 should be the number of rejected ICA components for run 2"
  echo "Input 21 should be the rejected ICA components for run 3"
  echo "Input 22 should be the number of rejected ICA components for run 3"
  echo "Input 23 should be the rejected ICA components for run 4"
  echo "Input 24 should be the number of rejected ICA components for run 4"
  echo "Input 25 should be the number of volumes in ses-01 runs"
  echo "Input 26 should be the end-tidal CO2 regressor (all runs concatentated)"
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
stim_file="${13}"
sub_ID="${14}"
output_dir="${15}"
mask="${16}"
rejComp_file1="${17}"
num_ica1="${18}"
rejComp_file2="${19}"
num_ica2="${20}"
rejComp_file3="${21}"
num_ica3="${22}"
rejComp_file4="${23}"
num_ica4="${24}"
vol1="${25}"
CO2_file="${26}"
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

  if [ ! -f ${tmp}/mot0_4runs.1D ]
  then
    # concatenate motion files
    cat "${motion_file1}" "${motion_file2}" "${motion_file3}" "${motion_file4}" >> ${tmp}/motAll_4runs.1D
    cat "${motion_deriv_file1}" "${motion_deriv_file2}" "${motion_deriv_file3}" "${motion_deriv_file4}" >> ${tmp}/motDerivAll_4runs.1D
    for i in $(eval echo "{0..5}")
    do
      1dcat ${tmp}/motAll_4runs.1D[${i}] >> ${tmp}/mot${i}_4runs.1D
      1dcat ${tmp}/motDerivAll_4runs.1D[${i}] >> ${tmp}/mot${i}_deriv_4runs.1D
    done

    # create empty sections for rejected ICA components
    for ((n=1; n<=$(( 3*${vol1} )); n++)) do echo -e "0";done >> ${tmp}/zeros234567_1.1D # after rej1
    for ((n=1; n<=${vol1}; n++)) do echo -e "0";done >> ${tmp}/zeros1_2.1D # before rej2
    for ((n=1; n<=$(( 2*${vol1} )); n++)) do echo -e "0";done >> ${tmp}/zeros34567_2.1D # after rej2
    for ((n=1; n<=$(( ${vol1} + ${vol1} )); n++)) do echo -e "0";done >> ${tmp}/zeros12_3.1D # before rej3
    for ((n=1; n<=${vol1}; n++)) do echo -e "0";done >> ${tmp}/zeros4567_3.1D # after rej3
    for ((n=1; n<=$(( ${vol1} + 2*${vol1} )); n++)) do echo -e "0";done >> ${tmp}/zeros123_4.1D # before rej4
    
    # make zeros23_1 be as many columns as rejected components 1 to match up later
    zeros234567_1="1dcat"
    for i in $(seq 1 1 ${num_ica1})
    do
      zeros234567_1="${zeros234567_1} ${tmp}/zeros234567_1.1D"
    done
    zeros234567_1="${zeros234567_1} >> ${tmp}/zeros234567_1all.1D"
    eval ${zeros234567_1}
    
    # make zeros1_2 be as many columns as rejected components 2 to match up later
    zeros1_2="1dcat"
    for i in $(seq 1 1 ${num_ica2})
    do
      zeros1_2="${zeros1_2} ${tmp}/zeros1_2.1D"
    done
    zeros1_2="${zeros1_2} >> ${tmp}/zeros1_2all.1D"
    eval ${zeros1_2}

    zeros34567_2="1dcat"
    for i in $(seq 1 1 ${num_ica2})
    do
      zeros34567_2="${zeros34567_2} ${tmp}/zeros34567_2.1D"
    done
    zeros34567_2="${zeros34567_2} >> ${tmp}/zeros34567_2all.1D"
    eval ${zeros34567_2}
    
    # make zeros12_3 be as many columns as rejected components 3 to match up later
    zeros12_3="1dcat"
    for i in $(seq 1 1 ${num_ica3})
    do
      zeros12_3="${zeros12_3} ${tmp}/zeros12_3.1D"
    done
    zeros12_3="${zeros12_3} >> ${tmp}/zeros12_3all.1D"
    eval ${zeros12_3}
    
    zeros4567_3="1dcat"
    for i in $(seq 1 1 ${num_ica3})
    do
      zeros4567_3="${zeros4567_3} ${tmp}/zeros4567_3.1D"
    done
    zeros4567_3="${zeros4567_3} >> ${tmp}/zeros4567_3all.1D"
    eval ${zeros4567_3}
    
    # make zeros12_3 be as many columns as rejected components 4 to match up later
    zeros123_4="1dcat"
    for i in $(seq 1 1 ${num_ica4})
    do
      zeros123_4="${zeros123_4} ${tmp}/zeros123_4.1D"
    done
    zeros123_4="${zeros123_4} >> ${tmp}/zeros123_4all.1D"
    eval ${zeros123_4}
    
    1dcat "${rejComp_file1}"\' >> ${tmp}/rejComp_file1_trans.1D
    1dcat "${rejComp_file2}"\' >> ${tmp}/rejComp_file2_trans.1D
    1dcat "${rejComp_file3}"\' >> ${tmp}/rejComp_file3_trans.1D
    1dcat "${rejComp_file4}"\' >> ${tmp}/rejComp_file4_trans.1D

    cat ${tmp}/rejComp_file1_trans.1D ${tmp}/zeros234567_1all.1D >> ${tmp}/rejAll_run1_4runs.1D
    cat ${tmp}/zeros1_2all.1D ${tmp}/rejComp_file2_trans.1D ${tmp}/zeros34567_2all.1D >> ${tmp}/rejAll_run2_4runs.1D
    cat ${tmp}/zeros12_3all.1D ${tmp}/rejComp_file3_trans.1D ${tmp}/zeros4567_3all.1D >> ${tmp}/rejAll_run3_4runs.1D
    cat ${tmp}/zeros123_4all.1D ${tmp}/rejComp_file4_trans.1D >> ${tmp}/rejAll_run4_4runs.1D

    for i in $(seq 1 1 ${num_ica1})
    do
      1dcat ${tmp}/rejAll_run1_4runs.1D[$((${i}-1))] >> ${tmp}/rej$((${i}-1))_run1_4runs.1D
    done
    for i in $(seq 1 1 ${num_ica2})
    do
      1dcat ${tmp}/rejAll_run2_4runs.1D[$((${i}-1))] >> ${tmp}/rej$((${i}-1))_run2_4runs.1D
    done
    for i in $(seq 1 1 ${num_ica3})
    do
      1dcat ${tmp}/rejAll_run3_4runs.1D[$((${i}-1))] >> ${tmp}/rej$((${i}-1))_run3_4runs.1D
    done
    for i in $(seq 1 1 ${num_ica4})
    do
      1dcat ${tmp}/rejAll_run4_4runs.1D[$((${i}-1))] >> ${tmp}/rej$((${i}-1))_run4_4runs.1D
    done
  fi

  # Create design matrix using 3dDeconvolve
  # Add the correct number of rejected ICA components to GLM
  run3dDeconvolve="3dDeconvolve -input ${input_file1} ${input_file2} ${input_file3} ${input_file4} -local_times -polort 4 -num_stimts $((${base_reg}+${num_ica1}+${num_ica2}+${num_ica3}+${num_ica4}))"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 1 "${tmp}/mot0_4runs.1D" -stim_label 1 MotionRx"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 2 "${tmp}/mot1_4runs.1D" -stim_label 2 MotionRy"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 3 "${tmp}/mot2_4runs.1D" -stim_label 3 MotionRz"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 4 "${tmp}/mot3_4runs.1D" -stim_label 4 MotionTx"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 5 "${tmp}/mot4_4runs.1D" -stim_label 5 MotionTy"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 6 "${tmp}/mot5_4runs.1D" -stim_label 6 MotionTz"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 7 "${tmp}/mot0_deriv_4runs.1D" -stim_label 7 MotionRx_d1"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 8 "${tmp}/mot1_deriv_4runs.1D" -stim_label 8 MotionRy_d1"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 9 "${tmp}/mot2_deriv_4runs.1D" -stim_label 9 MotionRz_d1"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 10 "${tmp}/mot3_deriv_4runs.1D" -stim_label 10 MotionTx_d1"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 11 "${tmp}/mot4_deriv_4runs.1D" -stim_label 11 MotionTy_d1"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 12 "${tmp}/mot5_deriv_4runs.1D" -stim_label 12 MotionTz_d1"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 13 "${CO2_file}" -stim_label 13 CO2"
  run3dDeconvolve="${run3dDeconvolve} -stim_file 14 "${stim_file}" -stim_label 14 AudioStim"

  for i in $(seq 1 1 ${num_ica1});
  do
    run3dDeconvolve="${run3dDeconvolve} -stim_file $((${base_reg}+${i})) "${tmp}/rej$((${i}-1))_run1_4runs.1D" -stim_label $((${base_reg}+${i})) "Rej${i}_Run1""
  done
  for i in $(seq 1 1 ${num_ica2});
  do
    run3dDeconvolve="${run3dDeconvolve} -stim_file $((${base_reg}+${num_ica1}+${i})) "${tmp}/rej$((${i}-1))_run2_4runs.1D" -stim_label $((${base_reg}+${num_ica1}+${i})) "Rej${i}_Run2""
  done
  for i in $(seq 1 1 ${num_ica3});
  do
    run3dDeconvolve="${run3dDeconvolve} -stim_file $((${base_reg}+${num_ica1}+${num_ica2}+${i})) "${tmp}/rej$((${i}-1))_run3_4runs.1D" -stim_label $((${base_reg}+${num_ica1}+${num_ica2}+${i})) "Rej${i}_Run3""
  done
  for i in $(seq 1 1 ${num_ica4});
  do
    run3dDeconvolve="${run3dDeconvolve} -stim_file $((${base_reg}+${num_ica1}+${num_ica2}+${num_ica3}+${i})) "${tmp}/rej$((${i}-1))_run4_4runs.1D" -stim_label $((${base_reg}+${num_ica1}+${num_ica2}+${num_ica3}+${i})) "Rej${i}_Run4""
  done

  run3dDeconvolve="${run3dDeconvolve} -x1D ${output_dir}/"${sub_ID}_matrix.1D" -x1D_stop" #save matrix but don't run analysis

  eval ${run3dDeconvolve}

  # Run GLM using 3dREMLfit
  3dREMLfit -input "${input_file1} ${input_file2} ${input_file3} ${input_file4}" \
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