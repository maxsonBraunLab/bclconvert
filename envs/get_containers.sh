#!/usr/bin/bash

#SBATCH --time=2:00:00
#SBATCH --partition=batch
#SBATCH --mem=8G
#SBATCH --cpus-per-task=1
#SBATCH --job-name get_containers
#SBATCH --output=logs/get_containers_%j.log
#SBATCH --exclude=cnode-07-[5-29],cnode-08-[1-35]

# run this on a compute node containing apptainer/singularity
# set container_destination_folder through command line argument

# runtime params
# container_destination_folder is assigned from command line input
# no spaces or special punctuation in folder paths
container_source_array=("docker://quay.io/nf-core/bclconvert:4.4.6" "docker://staphb/fastqc:0.13.0" "docker://staphb/multiqc:1.35")
container_destination_folder="$1"


# if destination folder doesn't exist, create it
if [ ! -d "$container_destination_folder" ];
then
	mkdir -p "$container_destination_folder"
fi

# pull containers into destination folder
for container_source in "${container_source_array[@]}"
do
	apptainer pull --dir "$container_destination_folder" "$container_source"
done

exit
