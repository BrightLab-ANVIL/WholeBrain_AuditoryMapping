#!/bin/sh

parent_dir="" 
method="ConsOrth_concat_sm"
version="14subs" 
masks_dir=""

DO_Randomise=1

#########################
####### Randomise ########
#########################

if [ "${DO_Randomise}" -eq 1 ]
then
  echo "Running Randomise"
  echo "*****************"

# TASK REGRESSORS 
for cond1 in Audio; do #regressor/condition to run analysis on 
cond2="0" #for paired 2-sample t-test cond1-cond2 (0 otherwise)
mask="${masks_dir}/mask" 
mask_location="Cerebellum"; 

perm=5000 # 5000 (for final testing) - maximum number of permutations / = 2^datasets
output_folder="${parent_dir}/derivatives/group"

contrastName="randomise_${cond1}-${cond2}_${mask_location}_${method}_${version}"
output_dir=${output_folder}/${contrastName}

if [ ! -d ${output_dir} ]
then
  mkdir ${output_dir}
fi

runMerge="fslmerge -t ${output_dir}/allbetamaps.nii.gz"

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
      if [ "${cond2}" -eq 0 ]
      then
        ### 1-sample t-test
        # combine all beta parameter maps
        bcoef="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_ICA_${method}/${subject}_${task}_TaskReg_bcoef_func2stand.nii.gz" 
        runMerge="${runMerge} ${bcoef}"
      fi
    done
  done
done

eval ${runMerge}
# run randomise for group-level analysis with TFCE
randomise -i ${output_dir}/allbetamaps.nii.gz -o ${output_dir}/${contrastName} \
  -m ${mask} -1 -T -v 5 -n ${perm} --glm_output
# remove -v 5 (variance smoothing with sigma 5mm) if sample size > 20
# -T does the following: threshold-free cluster enhancement; image remains voxel-wise and "un-clustered"

done
fi
