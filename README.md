# 📖 Overview

This is nextflow tutorial series divided into 6 parts. 

Here is an overview of the pipeline we are going to build: 

![Pipeline overview](images/pipeline_overview.png)

This simple pipeline starts with RAW FASTQ reads obtained from the SRA repository. Specifically, a [measles WGS sequencing sample](https://www.ncbi.nlm.nih.gov/sra?LinkName=biosample_sra&from_uid=61933769) obtained from a broader viral (non-SARS-CoV-2) surveillance effort at Wyoming PHL published under SRA project [PRJNA858824](https://www.ncbi.nlm.nih.gov/bioproject/PRJNA858824)

The pipeline then performs the following steps

1) Read QC on raw FASTQ reads with [FASTQC](https://www.bioinformatics.babraham.ac.uk/projects/fastqc/)
    - What is the quality of our reads off the sequencer?
2) Read trimming with [FASTP](https://github.com/opengene/fastp)
    - Removal of low quality reads and trimmming of low quality bases
	- Learning objective: installing a pre-built module
3) **Challenge task: adding a module alias**: Read QC on trimmed FASTQ reads with [FASTQC](https://www.bioinformatics.babraham.ac.uk/projects/fastqc/)
    - Does the quality of our reads improve post-trimming?
4) Read scrubbing on raw FASTQ reads with [read-it-and-keep](https://github.com/GlobalPathogenAnalysisService/read-it-and-keep)
    - If you anticipated submitting these sequences to a database and wanted to ensure removal of human reads
	- Learning objective: installing a custom module
5) **Challenge task: Exploring the priority of nextflow config files**:
	- modules.config vs nextflow.config vs custom configs
6) Read alignment with [bwa-mem2](https://github.com/bwa-mem2/bwa-mem2)
    - How well do our trimmed reads align to a reference genome?
	- Learning objective: installing a custom module and incorporating references
7) **Challenge task: Adding a parameter for tool choice**:
	- Read alignment via bwamem2 or bowtie2
8) Read alignment stats with [SAMtools](https://github.com/samtools/samtools)
    - Also converts SAM to BAM if you were to proceed with variant calling
	- Learning objective: installing a subworkflow
9) **Challenge task: Custom scripts with the bin directory**:
	- Creating a genomic coverage plot from the alignment stats
10) Results report generation with [MultiQC](https://github.com/multiqc/multiqc)
    - Aggregates results from our pipeline into a final report
	- Learning objective: Summarizing results into a readable report
11) **Challenge task: Migrating workflow outputs**:
	- Moving from publishDir directives to workflow outputs for results directory organization

<br>

In tutorial 1, we first learn how to install Nextflow, the nf-core command-line interface (CLI), and SRATools. We then use these tools to retrieve an existing pipeline from the nf-core community and set up the necessary components needed to run the pipeline. From there, we explore some of the inner-workings and organization of nextflow.

Then in tutorials 2-6, we work with the nf-core CLI to build the Nextflow pipeline and dive deeper in Nextflow syntax. Additional challenges are provided at the end of each tutorial to expand your learning. 

Also in tutorial 6, we learn how to obtain a public health community pipeline and troubleshoot updated features in recent versions of Nextflow. 

All of these tutorials are organized as branches and can be accessed by switching to a particular branch:

![Branches](images/branches.png)

From there, you can launch a GitHub [Codespace](https://github.com/features/codespaces), a cloud development environment that you can use to jump right into the tutorials:

![Codespace](images/codespace.png)

You're allocated a [free quota](https://docs.github.com/en/billing/concepts/product-billing/github-codespaces#free-quota) of GitHub Codespace usage per month. I recommend deleting your codespace at the end of each tutorial. Launching a subsequent branch will contain all prior progress made in previous tutorials. 

On each branch, the [README.md](https://github.com/JLC2141/mdhhs_nextflow_training/blob/tutorial_1/README.md) file provides a walkthrough tutorial to guide you at your own pace. 

# Table of contents
- [Tutorial 1](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_1)
- [Tutorial 2](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_2)
	- [Tutorial 2 challenge](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_2_challenge)
- [Tutorial 3](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_3)
	- [Tutorial 3 challenge](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_3_challenge)
- [Tutorial 4](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_4)
	- [Tutorial 4 challenge](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_4_challenge)
- [Tutorial 5](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_5)
	- [Tutorial 5 challenge](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_5_challenge)
- [Tutorial 6](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_6)
	- [Tutorial 6 challenge](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_6_challenge)
- [Tutorial complete](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_complete)

Have fun on your nextflowifying journey!