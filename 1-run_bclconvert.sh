#!/usr/bin/bash

#SBATCH --time=5:00:00
#SBATCH --partition=batch
#SBATCH --mem=48G
#SBATCH --cpus-per-task=12
#SBATCH --job-name=bclconvert
#SBATCH --output=logs/bclconvert_%j.log
#SBATCH --exclude=cnode-07-[5-29],cnode-08-[1-35]

# run this script from target output directory where demultiplexed FASTQ folder will be placed
# that way, log file is in that directory for future reference

# example command to run script:
## sbatch 1-run_bclconvert.sh

# set folder paths
## folder paths should have no slash (/) at end
## runfolder is the parent directory containing the raw sequencer output. In the runfolder, there should be a RunParameters.xml
## - example: "/home/groups/ravnica/seq/obnix/241213_VH00711_179_AAG5GK5M5"
## output directory is the parent directory in which the subfolder containing demultiplexed FASTQs will be outputted
## - example: "/home/groups/MaxsonLab/input-data2/CUTTAG/241213_VH00711_179_AAG5GK5M5_CUTTAG/demultiplexed"
## samplesheet_path is path to the SampleSheet.csv file used by bclconvert
runtime_container="/home/groups/MaxsonLab/software/singularity-containers/pipeline_containers/bclconvert/bclconvert_4.4.6.sif"
runfolder_directory=""
output_directory=""
samplesheet_path="SampleSheet.csv"


# echo current date/time into log file
echo -e "$(date)\n"

# echo bclconvert parameters to log file
echo "bclconvert parameters:"
echo "|-- Runfolder: ${runfolder_directory}"
echo "|-- Output directory: ${output_directory}"
echo "|-- Samplesheet: ${samplesheet_path}"

# run bclconvert
apptainer exec --bind "${runfolder_directory},${output_directory}" ${runtime_container} bcl-convert \
--bcl-input-directory ${runfolder_directory} \
--output-directory ${output_directory} \
--sample-sheet ${samplesheet_path} \
--bcl-sampleproject-subdirectories true \
--create-fastq-for-index-reads false \
--no-lane-splitting true \
--output-legacy-stats true \
--fastq-gzip-compression-level 7 \
--force

# echo current date/time into log file
echo -e "$(date)\n"

exit
