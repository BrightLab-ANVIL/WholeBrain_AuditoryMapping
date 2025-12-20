#!/bin/sh

DO_acf=0
DO_ClustSim=0
DO_Clusterize=1

parent_dir="" 
version="concat_sm"
sub_num="14subs" 
output_dir="${parent_dir}/derivatives/group"
cond2="0"
fxn="3dMEMA"
masks_dir=""
mask=${masks_dir}/MNI152_T1_2mm_brain.nii.gz # whole brain mask

pthr="005" # p-value threshold for clustering
athr="05" # alpha threshold for clustering

for cond1 in Audio 
do

for model in ICA_ConsOrth
do

output_folder="${output_dir}/${fxn}_${cond1}-${cond2}_${model}_${version}_${sub_num}"

#########################
##### Calculate acf #####
#########################

if [ "${DO_acf}" -eq 1 ]
then
  echo "Running acf"
  echo "*****************"

  ## Audio Condition (REML_Model for ISMRM and paper)
  # Calculate acf for each individual subject/scan using 3dFWHMx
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
        run3dFWHMx="3dFWHMx -mask ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.tedana_run1/desc-optcom_bold_mask.nii.gz"
        run3dFWHMx="${run3dFWHMx} -input ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}/${subject}_${task}_errts.nii.gz -acf ${output_folder}/${subject}_${task}_acf_emp.1D"
        run3dFWHMx="${run3dFWHMx} > ${output_folder}/${subject}_${task}_acf.1D"
        eval ${run3dFWHMx}
      done
    done
  done

  # Calculate average acf across all subjects/scans
  awk 'FNR == 1 { nfiles++; ncols = NF }
     { for (i = 1; i < NF; i++) sum[FNR,i] += $i
       if (FNR > maxnr) maxnr = FNR
     }
     END {
         for (line = 2; line <= maxnr; line++)
         {
             for (col = 1; col < ncols; col++)
                  printf "  %f", sum[line,col]/nfiles;
             printf "\n"
         }
     }' ${output_folder}/sub-*_acf.1D > ${output_folder}/allSub_acf.1D

fi

##########################
### Cluster simulation ###
##########################

if [ "${DO_ClustSim}" -eq 1 ]
then
  echo "Cluster Simulation"
  echo "*****************"

  # Obtain ACF values
  acf_file="${output_folder}/allSub_acf.1D"

  read -ra values < ${acf_file}

  # Assign the values to individual variables
  value1=${values[0]}
  value2=${values[1]}
  value3=${values[2]}

  # Get cluster information
  3dClustSim -prefix "${output_folder}/${fxn}_${cond1}-${cond2}_${version}_clustSim" \
    -mask ${mask} -acf  ${value1}  ${value2}  ${value3} -iter 10000

fi

##########################
####### Clusterize #######
##########################

if [ "${DO_Clusterize}" -eq 1 ]
then
  echo "Clusterize"
  echo "*****************"

  # Find number of voxels at a specific pthr and athr =.05 (extract from clustSim file)
  clustSim_file="${output_folder}/3dMEMA_${cond1}-${cond2}_${version}_clustSim.NN1_bisided.1D" #change the parameters manually below based on desired clustering (e.g. -1sided, -2sided, -bisided)
  target_row=4 #4 for p = 0.005, 6 for p = 0.001
  target_column=3 #3 for a = 0.05
  clustNum=$(awk -v row="$target_row" -v col="$target_column" '/^[^#]/{line_count++; if(line_count==row){for(i=1;i<=NF;i++) if($i!~/^#/){if(++count==col){print $i;exit}}}}' "$clustSim_file" | sed 's/^#.*$//')
  rounded_clustNum=$(( (${clustNum%.*} + 1) ))
  echo "Minimum cluster size is $rounded_clustNum"

  ## Actually threshold and cluster group results based on info from 3dClustSim
  ## You will need to change the parameters manually below based on results of 3dClustSim and the desired clustering (e.g. -1sided RIGHT_TAIL, -2sided, -bisided)
  3dClusterize -inset "${output_folder}/${fxn}_${cond1}-${cond2}_${model}_${version}+tlrc.BRIK" \
  -mask ${mask} -ithr 1 -idat 0 -bisided p=0.${pthr} -NN 1 -clust_nvox ${rounded_clustNum} \
  -pref_dat "${output_folder}/${fxn}_${cond1}-${cond2}_${model}_${version}_clusters_bcoef_p${pthr}_a${athr}.nii.gz"

  ## Extract stats from group analysis bucket for ease of plotting in FSL as transparent underlay
  # Extract tstat [1]
  3dbucket -prefix "${output_folder}/${fxn}_${cond1}-${cond2}_${model}_${version}_tstat.nii.gz" \
  "${output_folder}/${fxn}_${cond1}-${cond2}_${model}_${version}+tlrc"[1]

  # Extract bcoef [0]
  3dbucket -prefix "${output_folder}/${fxn}_${cond1}-${cond2}_${model}_${version}_bcoef.nii.gz" \
  "${output_folder}/${fxn}_${cond1}-${cond2}_${model}_${version}+tlrc"[0]

fi

done ## End model loop

done ## end regressor loop
