#!/usr/bin/bash

#SBATCH --time=2:00:00
#SBATCH --partition=batch
#SBATCH --mem=1G
#SBATCH --cpus-per-task=1
#SBATCH --job-name run_multiqc
#SBATCH --output=logs/run_multiqc_%j.log
#SBATCH --exclude=cnode-07-[5-29],cnode-08-[1-35]

# This script runs multiqc to aggregate FastQC and other BCL sequencing info present in the folders of a sequencing experiment downloaded from Nix or another lab's sequencer. 

# This script should be run from the parent folder of the FastQC, Reports folders for a sequencing run.

# set runtime parameters
## report title is just a name you want to give the experiment
## - example: "241213_HCarlson_CUTTAG"
runtime_container="/home/groups/MaxsonLab/software/singularity-containers/pipeline_containers/bclconvert/multiqc_1.35.sif"
report_title=""
output_dir="MultiQC" #create output directory within current working directory 

apptainer exec ${runtime_container} multiqc -i $report_title -o $output_dir FastQC Reports

exit
