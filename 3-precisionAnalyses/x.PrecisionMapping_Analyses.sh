#!/bin/bash

#######################################
# Choose analysis options below (1=run)
#######################################
DO_TopPer=0
DO_TopPer_transform=0
DO_ROI_transform=0
DO_SigActivation=1

parent_dir=""
mask_dir=""
whole_brain="MNI152_T1_2mm_brain"
task="AUDIO"
run_num=4 #Number of concatenated runs
ses_num=1 #If runs are from the same session ses_num=1; otherwise ses_num=2
version="ConsOrth_concat${run_num}runs_sm_${ses_num}ses"
model="ICA" #ICA, SE

################################
################################
################################

for subject in sub-01 sub-02 sub-03
do

for session in ses-02
do

output_folder="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}"
space="func" # standard, func

echo "*********************"
echo "Processing ${subject}"
echo "*********************"

if [ "${DO_TopPer}" -eq 1 ]

then
  echo "****************************"
  echo "Running Extract top %"
  echo "****************************"


  for ROI in thalamus_thr50 cerebellum brainstem; do
    if [ $ROI == 'thalamus_thr50' ] ; then
      mask_name="harvardoxford-subcortical_prob_CombinedThalamus_thr50_CORRECT_dilateSitekMGN_bin"
    elif [ $ROI == 'brainstem' ] ; then
      mask_name="harvardoxford-subcortical_Brainstem_thr25_extend-IC_CORRECT_bin"
    elif [ $ROI == 'cerebellum' ] ; then
      mask_name="mni_prob_Cerebellum_p50_2mm_bin"
    fi
    

  above=95 # 95(top 5%)

  if [ $space == 'standard' ] ; then
    mask="${mask_dir}/${mask_name}" #standard mask

    input_file="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}/${subject}_AUDIO_TaskReg_tstat_func2stand"
    output_file="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}/${subject}_AUDIO_TaskReg_tstat_${ROI}_thrP${above}_func2stand"

    if [ ! -f ${input_file}_${ROI}.nii.gz ] ; then
      3dcalc -a ${input_file}.nii.gz -b ${mask}.nii.gz -expr 'a*b' -prefix ${input_file}_${ROI}.nii.gz # extract mask area of tstat
    fi

    bcoef_file="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}/${subject}_AUDIO_TaskReg_bcoef_func2stand"
    if [ ! -f ${bcoef_file}_${ROI}.nii.gz ] ; then
      3dcalc -a ${bcoef_file}.nii.gz -b ${mask}.nii.gz -expr 'a*b' -prefix ${bcoef_file}_${ROI}.nii.gz # extract mask area of bcoef
    fi
    
    fslmaths ${input_file}_${ROI}.nii.gz -thrP ${above} ${output_file}.nii.gz # find top X% of tstats within mask

  elif [ $space == 'func' ] ; then
    mask="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${mask_name}_stand2func_bin"

    if [ ! -f ${mask}.nii.gz ] ; then
      # Transform mask to functional space
      ./x.PreProc_Transform_nonlin.sh ${mask_dir}/${mask_name} \
        ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.bet/${subject}_AudioRun1-SBREF_1_dc_bet_ero \
        ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${subject}_${session}_${task}_stand2func_warp \
        ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm \
        stand2func

      fslmaths ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${mask_name}_stand2func.nii.gz -bin ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${mask_name}_stand2func_bin.nii.gz # binarize mask
    fi

    input_file="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}/${subject}_AUDIO_TaskReg_tstat"
    output_file="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}/${subject}_AUDIO_TaskReg_tstat_${ROI}_thrP${above}"

    if [ ! -f ${input_file}_${ROI}.nii.gz ] ; then
      3dcalc -a ${input_file}.nii.gz -b ${mask}.nii.gz -expr 'a*b' -prefix ${input_file}_${ROI}.nii.gz # extract mask area of tstat
    fi

    bcoef_file="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}/${subject}_AUDIO_TaskReg_bcoef"
    if [ ! -f ${bcoef_file}_${ROI}.nii.gz ] ; then
      3dcalc -a ${bcoef_file}.nii.gz -b ${mask}.nii.gz -expr 'a*b' -prefix ${bcoef_file}_${ROI}.nii.gz # extract mask area of bcoef
    fi
  
    fslmaths ${input_file}_${ROI}.nii.gz -thrP ${above} ${output_file}.nii.gz # find top X% of tstats within mask  
  fi
  done # end ROI loop
fi

if [ "${DO_TopPer_transform}" -eq 1 ]

then
  echo "****************************"
  echo "Running transform top %"
  echo "****************************"


  for ROI in thalamus_thr50 cerebellum brainstem; do 
    if [ $ROI == 'thalamus_thr50' ] ; then
      mask_name="harvardoxford-subcortical_prob_CombinedThalamus_thr50_CORRECT_dilateSitekMGN_bin"
    elif [ $ROI == 'brainstem' ] ; then
      mask_name="harvardoxford-subcortical_Brainstem_thr25_extend-IC_CORRECT_bin"
    elif [ $ROI == 'cerebellum' ] ; then
      mask_name="mni_prob_Cerebellum_p50_2mm_bin"
    fi
    

  above=95 #95(top 5%)

  bcoef_file="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}/${subject}_AUDIO_TaskReg_bcoef"
  if [ ! -f ${bcoef_file}_func2anat.nii.gz ] ; then
        # Transform output file (topPer) to anatomical space
        ./x.PreProc_Transform_lin.sh ${bcoef_file} \
          ${parent_dir}/derivatives/${subject}/ses-01/anat/T1_biascorr_brain \
          ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${subject}_${session}_${task}_func2anat \
          ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version} \
          func2anat
  fi

  input_file="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}/${subject}_AUDIO_TaskReg_tstat"
  if [ ! -f ${input_file}_func2anat.nii.gz ] ; then
        # Transform output file (topPer) to anatomical space
        ./x.PreProc_Transform_lin.sh ${input_file} \
          ${parent_dir}/derivatives/${subject}/ses-01/anat/T1_biascorr_brain \
          ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${subject}_${session}_${task}_func2anat \
          ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version} \
          func2anat
  fi

  output_file="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}/${subject}_AUDIO_TaskReg_tstat_${ROI}_thrP${above}"
  if [ ! -f ${output_file}_func2anat.nii.gz ] ; then
        # Transform output file (topPer) to anatomical space
        ./x.PreProc_Transform_lin.sh ${output_file} \
          ${parent_dir}/derivatives/${subject}/ses-01/anat/T1_biascorr_brain \
          ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${subject}_${session}_${task}_func2anat \
          ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version} \
          func2anat
  fi

  if [ ! -f ${output_file}_func2stand.nii.gz ] ; then
        # Transform output file (topPer) to standard space
        ./x.PreProc_Transform_nonlin.sh ${output_file} \
            ${mask_dir}/${whole_brain} \
            ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${subject}_${session}_${task}_func2stand_warp \
            ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version} \
            func2stand
  fi

  done # end ROI loop
fi

if [ "${DO_ROI_transform}" -eq 1 ]

then
  echo "****************************"
  echo "Running transform ROI"
  echo "****************************"

    for ROI in cerebellum_whole; do 
    if [ $ROI == 'MGN' ] ; then
      mask_name="Sitek-sub-invivo_MNI_MGN_combined_2mm_bin"
    elif [ $ROI == 'IC' ] ; then
      mask_name="Sitek-sub-invivo_MNI_IC_combined_2mm_bin"
    elif [ $ROI == 'cerebellum' ] ; then
      mask_name="cerebellum_mnifnirt_prob_Combined_VIIbVIIIa_thr50_2mm_bin"
    elif [ $ROI == 'group_randomise' ] ; then
      mask_name="randomise_Audio-0_Thalamus_thr50_ConsOrth_concat_sm_14subs_tfce_corrp_tstat1_thr95_bin"
    elif [ $ROI == 'thalamus_thr50' ] ; then
      mask_name="harvardoxford-subcortical_prob_CombinedThalamus_thr50_CORRECT_dilateSitekMGN_bin"
    elif [ $ROI == 'cerebellum_whole' ] ; then
      mask_name="mni_prob_Cerebellum_p50_2mm_bin"
    elif [ $ROI == 'brainstem' ] ; then
      mask_name="harvardoxford-subcortical_Brainstem_thr25_extend-IC_CORRECT_bin"
    fi

      mask="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${mask_name}_stand2func_bin"
      if [ ! -f ${mask}.nii.gz ] ; then
        # Transform mask to functional space
        ./x.PreProc_Transform_nonlin.sh ${mask_dir}/${mask_name} \
          ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.bet/${subject}_AudioRun1-SBREF_1_dc_bet_ero \
          ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${subject}_${session}_${task}_stand2func_warp \
          ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm \
          stand2func

        fslmaths ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${mask_name}_stand2func.nii.gz -bin ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${mask_name}_stand2func_bin.nii.gz # binarize mask
      fi

      if [ ! -f ${mask}_func2anat.nii.gz ] ; then
        # Transform output file (topPer) to anatomical space
        ./x.PreProc_Transform_lin.sh ${mask} \
          ${parent_dir}/derivatives/${subject}/ses-01/anat/T1_biascorr_brain \
          ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${subject}_${session}_${task}_func2anat \
          ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm \
          func2anat
        
        fslmaths ${mask}_func2anat.nii.gz -bin ${mask}_func2anat_bin.nii.gz # binarize mask
      fi

    done # end ROI loop
fi

if [ "${DO_SigActivation}" -eq 1 ]

then
  echo "****************************"
  echo "Running subject-level significant activation"
  echo "****************************"

  input_file="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}/${subject}_AUDIO_TaskReg_tstat"
  brain_mask=${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.tedana_run1/desc-optcom_bold_mask.nii.gz
  matrix_file="${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version}/${subject}_AUDIO_matrix.1D"
  alpha=05
  ROI="wholeBrain"

  sig_file="${input_file}_fdrp${alpha}_${ROI}"
  if [ ! -f ${sig_file}.nii.gz ] ; then
    ./x.Subject_SigActivation.sh ${input_file} ${brain_mask} ${matrix_file} ${alpha} ${ROI}
  fi
  
  if [ ! -f ${sig_file}_func2anat.nii.gz ] ; then
    # Transform output file (sig_file) to anatomical space
    ./x.PreProc_Transform_lin.sh ${sig_file} \
      ${parent_dir}/derivatives/${subject}/ses-01/anat/T1_biascorr_brain \
      ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.reg_2mm/${subject}_${session}_${task}_func2anat \
      ${parent_dir}/derivatives/${subject}/${session}/func/${task}/output.GLM_${model}_${version} \
      func2anat
          
    fslmaths ${sig_file}_func2anat.nii.gz -bin ${sig_file}_func2anat_bin.nii.gz # binarize mask
  fi

fi

done # end session loop
done # end subject loop