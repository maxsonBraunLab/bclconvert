# bclconvert

This repo contains an Singularity/Apptainer-based workflow that takes sequencing output from an Illumina sequencer, uses BCL Convert to demultiplex reads and convert them to FASTQ format, and runs basic quality control on the raw data. This workflow replaces the bcl2fastq workflow found [here](https://github.com/maxsonBraunLab/bcl2fastq).

## Part A: Setup

**NOTE:** Some of the setup instructions are tailored for Maxson and Braun Lab needs and for working on Oregon Health and Science University's Linux-based high-performance computing cluster (ARC, formerly Exacloud). If you have access to another computing cluster, then some steps may need to be modified accordingly.


### 1. Access sequencing data

If you have access to the original raw sequencer output, then you can check the `RunParameters.xml`, `RunInfo.xml`, and `RunCompletionStatus.xml` for  information about the sequencing run, such as `<ExperimentName>` and read/index cycle settings. You do not need to copy the data to your workspace. You can just give BCL Convert the path to the original sequencing run folder.

If you do not have access to the original sequencer output, then you can request that someone in the lab with access copy or demultiplex the data for you.

For Maxson and Braun Lab users generating data with the Adey Lab's sequencer, a [private repo here](https://github.com/maxsonBraunLab/adey_sequencer_data_retrieval) contains more info about data access.


### 2. Create file/folder structure

This section is intended to help users create a consistent folder structure for data.

First, create a folder specifically for your dataset. Within this main folder, create a subfolder for demultiplexed data (example folder structure below).

Example folder structure:

```bash
EXP250101JM_CUTTAG
└── demultiplexed
```

On the command line, navigate into the main dataset folder, then clone this Github repo into the `demultiplexed` folder:

```bash
# navigate to the main dataset folder
cd /path/to/main/dataset/folder

# git clone repo into demultiplexed folder
git clone https://github.com/maxsonBraunLab/bclconvert.git demultiplexed
```

Example file structure after git cloning repo:

```bash
EXP250101JM_CUTTAG
└── demultiplexed
    ├── 1-run_bclconvert.sh
    ├── 2-run_fastqc.sh
    ├── 3-run_multiqc.sh
    ├── README.md
    ├── SampleSheet.csv
    └── envs
```


### 3. Get containers

Containers for tools such as BCL Convert, FastQC, and MultiQC can be pulled locally into Singularity Image Format (SIF) files from container registries such as Docker Hub or Quay.

If you have access to the MaxsonLab storage space on ARC, workflow containers have already been pulled into a common folder for shared use. Paths to these containers are already included as the default runtime settings in workflow scripts.

By default, Singularity/Apptainer will create and use a cache directory in your personal user home folder (i.e. in `/home/users/<username>`). This may create problems as there is limited space in a user's personal home folder on ARC. To avoid issues with space in your home folder, you can set the Singularity/Apptainer cache directory path to a folder in your lab group directory like this:

```bash
# make a cache folder inside your lab user folder 
mkdir /home/groups/MaxsonLab/<your_user_folder>/cache

# make the path to the cache folder accessible to other processes
export SINGULARITY_CACHEDIR="/home/groups/MaxsonLab/<your_user_folder>/cache"
export APPTAINER_CACHEDIR="/home/groups/MaxsonLab/<your_user_folder>/cache"
```

To avoid having to export variable values every session, you can add the `export` lines above to your `~/.bashrc` file. Otherwise, run the `export` command before executing the workflow.

If you do not have lab ARC access, you can pass a command line argument to the container retrieval script (`envs/get_containers.sh`) when executing it to set the `container_destination_folder`. For example:

```bash
sbatch envs/get_containers.sh /path/to/destination/folder
```


### 4. Prepare SampleSheet.csv

BCL Convert reads an Illumina v2 sample sheet, a CSV file with four sections (see `SampleSheet.csv` for example template):

#### A. [Header]

* `FileFormatVersion,2` is the only line needed. It marks the file as a v2 sample sheet.

#### B. [Reads]

* Copy the read and index cycle numbers from `RunParameters.xml` (in the original sequencing run folder) into the Read1Cycles, Read2Cycles, Index1Cycles, and Index2Cycles settings in the sample sheet.

#### C. [BCLConvert_Settings]

* `BarcodeMismatchesIndex1`, `BarcodeMismatchesIndex2`: Mismatches allowed per index sequence (0, 1 or 2). Workflow default is 1. If you run into barcode collision issues with indexes having very similar sequences, then you may need to set the mismatches to 0.

* `OverrideCycles`: For a conventional run where you want to use every index/read cycle as listed in `RunParameters.xml`, you can exclude this line from the sample sheet. Include this setting if you want to mask cycles, such as when your actual index sequences are shorter than the number of index cycles set for the sequencing run (e.g. you have 6bp indexes but the sequencer was set to run 8 index cycles). See [Base masking](#base-masking) section below for common situations and settings.

#### D. [BCLConvert_Data]

* Here, you will need to set sample-level info columns such as Sample_ID, Sample_Project, Index, and Index2.

* __Sample_ID__: A unique name given to each sample. No spaces or unusual characters allowed, but dashes (-) and underscores (_) are permitted.
	- Examples: 
		- SETBP1-D868N_1_H3K4me3
		- SETBP1-D868N_2_H3K4me3
		- SETBP1-D868N_3_H3K4me3
		- LUC_1_H3K4me3
		- LUC_2_H3K4me3
		- LUC_3_H3K4me3

* __Sample_Project__: A descriptive project name. No spaces or unusual characters allowed, but dashes (-) and underscores (_) are permitted. This name will also be used for the folder in which the demultiplexed FASTQ files will be outputted. 
	- Example: 230724_MT_MH_CUTTAG (YYMMDD_initials_seqtype)

	If you have multiple separate experiments that were pooled together, then you can separate the FASTQ files for each experiment into a separate folder by specifying different project names.

* __Index__: Index 1 (i7) sequences
* __Index2__: Index 2 (i5) sequences, if used. If Index2Cycles is set to 0 and no unique i5 indexes were used in sequencing libraries, then exclude this column from samplesheet. 

	Note that for the NextSeq 2000, BCL Convert will automatically reverse-complement the Index2 sequences provided in the samplesheet, so you will need to provide the forward sequences.

* __OverrideCycles__: Optional. See [Base masking](#base-masking) section below for common situations and settings.

#### Base masking

The sample sheet's `OverrideCycles` setting tells BCL Convert which read/index cycles to consider and which to ignore when demultiplexing (base masking). When listed under the [BCLConvert_Settings] section, the `OverrideCycles` settings apply uniformly to all samples. However, when listed as a column under the [BCLConvert_Data] section, `OverrideCycles` can be set for each individual sample. This is useful if you have multiple experiments with different index lengths sequenced on the same flow cell, and the sequencer was set to use the number of index cycles from one of the experiments.

The read/index order for `OverrideCycles` is Read1;Index1;Index2;Read2. The base masking settings for each read/index cycle are separated by `;`. BCL Convert recognizes the following base-masking codes:

| Code | Meaning |
|---|---|
| `Y` | read cycle: written to the FASTQ |
| `I` | index cycle: used for demultiplexing |
| `U` | UMI: moved to the read name |
| `N` | masked cycle: ignore cycle |

Example base masking settings for a sequencing run where read1 = 61, index1 = 8, index2 = 8, read2 = 61:

| Situation | OverrideCycles settings | [BCLConvert_Data] settings |
|---|---|---|
| use all cycles | exclude OverrideCycles from samplesheet | list 8bp `Index1` and `Index2` for each sample |
| actual i7 and i5 indexes are 6bp, NextSeq 1000/2000 or NovaSeq X | `Y61;I6N2;N2I6;Y61` | list 6bp `Index1` and `Index2` for each sample |
| actual i7 and i5 indexes are 6bp, MiSeq or NovaSeq 6000 | `Y61;I6N2;I6N2;Y61` | list 6bp `Index1` and `Index2` for each sample |
| single-index libraries (8bp i7, ignore the i5 read) | `Y61;I8;N8;Y61` | delete the `Index2` column |
| drop the last base of each read | `Y60N1;I8;I8;Y60N1` | list 8bp `Index1` and `Index2` for each sample |

__Note:__ Wildcards (e.g. `Y*;I*;I*;Y*`) work with bcl2fastq but not BCL Convert. For the latter, cycle numbers must be specified.

For short i7 indexes, masked cycles are always at the end (e.g. `I6N2`).

For short i5 indexes, which end to mask depends on the instrument. If `RunInfo.xml` marks the second index read `IsReverseComplement="Y"` (NextSeq 1000/2000, NovaSeq X), mask the beginning (e.g. `N2I6`). Without that tag (forward-strand instruments such as MiSeq), mask the end (e.g. `I6N2`).


### 5. Set runtime parameters in scripts

You will need to set a few runtime paths/parameters as described in the instructions in each of the following scripts:

* __1-run_bclconvert.sh__: Set the `runfolder_directory` and `output_directory` paths. 
* __2-run_fastqc.sh__: Set the `fastq_folders_array` path(s)
* __3-run_multiqc.sh__: Set the `report_title`


## Part B: Run workflow

On the command line, navigate into the `demultiplexed` folder. 

To run the demultiplexing script with ARC computing resources, you can submit a job to SLURM:

```bash
sbatch 1-run_bclconvert.sh
```

After submitting the demultiplexing job, you can set the next script (FastQC report generation) to run if the previous job is successful. To do this, you will need the SLURM job ID from the previous job submission.

For example, if the demultiplexing job ID is 12345678, then you can set the FastQC job to depend on the success of the demux job in order to run:

```bash
sbatch --dependency=afterok:12345678 2-run_fastqc.sh
```

Similarly, you can run MultiQC to aggregate all QC info and demultiplexing stats into a single HTML report. For example, if the  FastQC job ID is 33334444, then you can submit the MultiQC job to depend on the success of the FastQC job in order to run:

```bash
sbatch --dependency=afterok:33334444 3-run_multiqc.sh
```
