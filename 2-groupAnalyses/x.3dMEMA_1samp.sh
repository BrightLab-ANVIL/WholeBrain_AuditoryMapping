#!/bin/sh

parent_dir=""
version="concat_sm"
sub_num="14subs" 
output_dir="${parent_dir}/derivatives/group"
mask="{path}/MNI152_T1_2mm_brain" # whole brain mask

for model in ICA_ConsOrth 
do

for cond1 in Audio; do #regressor/conditions to run analysis on

output_folder="${output_dir}/3dMEMA_${cond1}-0_${model}_${version}_${sub_num}"

if [ ! -d ${output_folder} ]
then
  mkdir ${output_folder}
fi

run3dMEMA="3dMEMA -prefix ${output_folder}/3dMEMA_${cond1}-0_${model}_${version}"
run3dMEMA="${run3dMEMA} -conditions ${cond1}"

run3dMEMA="${run3dMEMA} -set ${cond1}"

  for subject in sub-01 sub-02 sub-03 sub-04 sub-05 sub-06 sub-07 sub-08 sub-09 sub-10 sub-11 sub-12 sub-13 sub-14
  do
    if [ ${subject} == "sub-10" ]; 
    then
      declare -a ses_num=("ses-04")
    else
      declare -a ses_num=("ses-01")
    fi

    for session in ${ses_num[@]} 
    do
      for task in AUDIO
      do
        bcoef="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}/${subject}_${task}_TaskReg_bcoef_func2stand.nii.gz"
        tstat="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}/${subject}_${task}_TaskReg_tstat_func2stand.nii.gz"
        run3dMEMA="${run3dMEMA} ${subject} ${bcoef} ${tstat}"

        if [ ! -f ${tstat} ]
        then
          for stat in bcoef tstat
          do
            ./x.PreProc_Transform_nonlin.sh "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}/${subject}_${task}_TaskReg_${stat}" \
            "${mask}" \
            "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${subject}_${session}_${task}_func2stand_warp" \
            "${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}" \
              func2stand
          done
        fi
      done
    done
  done

run3dMEMA="${run3dMEMA} -jobs 8"
run3dMEMA="${run3dMEMA} -max_zeros 0.25 -model_outliers"
run3dMEMA="${run3dMEMA} -mask ${mask}.nii.gz "

eval ${run3dMEMA}

done
done
