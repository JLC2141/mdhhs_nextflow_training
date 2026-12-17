# Table of contents
- [Overview](#-overview)
- [Tutorial 6](#-tutorial-6)
- [Part I](#part-i-preparing-multiqc-report)
- [Part II](#part-ii-alter-workflow-to-accommodate-fastqc-module-aliases-and-fix-multiqc-organization)
- [Part III](#part-iii-downloading-running-and-troubleshooting-a-cdc-nextflow-pipeline)
- [Challenge](#challenge-migrating-to-workflow-outputs)
- [Extra resources](#extra-resources)

# 📖 Overview


![Pipeline overview](images/pipeline_overview.png)

This simple pipeline starts with RAW FASTQ reads obtained from the SRA repository. Specifically, a [measles WGS sequencing sample](https://www.ncbi.nlm.nih.gov/sra?LinkName=biosample_sra&from_uid=61933769) obtained from a broader viral (non-SARS-CoV-2) surveillance effort at Wyoming PHL published under SRA project [PRJNA858824](https://www.ncbi.nlm.nih.gov/bioproject/PRJNA858824)

The pipeline then performs the following steps

1) Read QC on raw FASTQ reads with [FASTQC](https://www.bioinformatics.babraham.ac.uk/projects/fastqc/)
    - What is the quality of our reads off the sequencer?
2) Read trimming with [FASTP](https://github.com/opengene/fastp)
    - Removal of low quality reads and trimmming of low quality bases
3) **Challenge task**: Read QC on trimmed FASTQ reads with [FASTQC](https://www.bioinformatics.babraham.ac.uk/projects/fastqc/)
    - Does the quality of our reads improve post-trimming?
4) Read scrubbing on raw FASTQ reads with [read-it-and-keep](https://github.com/GlobalPathogenAnalysisService/read-it-and-keep)
    - If you anticipated submitting these sequences to a database and wanted to ensure removal of human reads
5) Read alignment with [bwa-mem2](https://github.com/bwa-mem2/bwa-mem2)
    - How well do our trimmed reads align to a reference genome?
6) Read alignment stats with [SAMtools](https://github.com/samtools/samtools)
    - Also converts SAM to BAM if you were to proceed with variant calling
7) Results report generation with [MultiQC](https://github.com/multiqc/multiqc)
    - Aggregates results from our pipeline into a final report

<br>

# 📖 Tutorial 6

The objectives of this tutorial are:
1) Organize results into the MultiQC report
2) Download and launch a CDC-available nextflow pipeline 
3) Understand a recent and significant change made in Nextflow v26.04
4) Optional challenge: Migrating to workflow outputs

<br> 

# Getting started

**Make sure that you are signed-in to your GitHub account.**

Navigate to the GitHub repo for the nextflow tutorial, [here](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_6).

Select the `branch` icon and select the `tutorial_6` branch.

The webpage will reload. Confirm that the `tutorial_6` branch is loaded. Select the green <> Code icon, the Codespaces tab, and then select `Create codespace on tutorial_6`.

![Codespace launch](images/launch_codespace.png)

> [!NOTE]
> This will launch a codespace with 2 CPUs, 8 GB RAM, and 32 GB storage capacity <br>
> This is the default minimal virtual machine option for a GitHub codespace <br>

<br>

You will notice that we are at a checkpoint from our progress made up to the end of `tutorial 5`. Our nextflow pipeline is already downloaded along with the incorporation of the `FASTQC` module aliases, `FASTQC_RAW` and `FASTQC_TRIMMED`, the `FASTP` module, the `READITANDKEEP` module, the `BWAMEM2_INDEX`/`BWAMEM2_MEM` and `BOWTIE2_BUILD`/`BOWTIE2_ALIGN` alignment modules, the `BAM_SORT_STATS_SAMTOOS` subworkflow (and accompanying `SAMTOOlS` modules), and the `SAMTOOLS_DEPTH` module. 

<br>

![Tutorial 5 checkpoint](images/tutorial_5_cp.png)

In addition, I've also added the components covered in the `tutorial 5 challenge`, which was incorporating a custom script (via the `bin/` directory) with a custom module (`COVERAGEPLOT`) to create a coverage depth plot. 

![coverageplot module](images/coverageplot_module.png)

In the workflowflow script (`myfirstpipeline.nf`), the sorted `BAM` file output from the `BAM_SORT_STATS_SAMTOOLS` subworkflow was used as input into the `SAMTOOLS_DEPTH` module. The `SAMTOOLS_DEPTH` module output a `tsv` file with coverage depth stats at each nucleotide site in the `MH356245.1` measles D8 genotype reference genome. This output was used as input into the `COVERAGEPLOT` module:


![coverageplot module workflow](images/coverage_plot_workflow.png)


 where a custom `R` script was run to generate a `pdf` file containing a plot of the coverage depth vs nucleotide position:


 ![coverage plot](images/cov_plot.png)


I encourage you to work through the `tutorial_challenge_5` to learn more about the implementation of custom scripts via the nextflow `bin/` directory. Access the branch for `tutorial_5_challenge`, [here](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_5_challenge), and start the challenge, [here](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_5#challenge-add-a-custom-module-to-incorporate-a-custom-script-via-the-bin-directory).


# Part I: Preparing MultiQC report

[MultiQC](https://seqera.io/multiqc/) is an open-source tool, pre-built into nextflow pipelines created with the nf-core CLI, for aggregating bioinformatics results into an `HTML` report. Unfortunately, it doesn't support all tools we included into our pipeline. 

But, you can view MultiQC-supported tools, [here](https://docs.seqera.io/multiqc/modules/).

<br>

<details>
<summary> Can you determine which tools within our pipeline are supported by MultiQc? Reveal solution, here</summary>

- FASTQC
- FASTP
- BOWTIE2
- SAMTOOLS

However, we will skip the incorporation of BOWTIE2 because this is redundant with outputs from SAMTOOLS

</details>

<br>


We will incorporate the results from each of these tools (`FASTQC`, `FASTP`, and `SAMTOOLS`) into our `MultiQC` report one-by-one.

### FASTQC MultiQC

Let's start with `FASTQC`

Recall when we first created our nextflow pipeline via the nf-core CLI, the `FASTQC` module was automatically installed for us and incorporated into our `launchDir/nf-core-myfirstpipeline/workflows/myfirstpipeline.nf` script. 

After the module declaration (`FASTQC`): 

 ![fastqc original](images/fastqc_original.png)

a multiqc channel was written as follows:

`ch_multiqc_files = ch_multiqc_files.mix(FASTQC.out.zip.map{ _meta, file -> file })`


Now, we have since updated this section of the workflow to accommodate the `FASTQC` module aliases:

![fastqc now](images/fastqc_now.png)

and so the multiqc channel is now written as follows:

`ch_multiqc_files = ch_multiqc_files.mix(FASTQC_RAW.out.zip.map{ _meta, file -> file })`

But the underlying structure still remains. Let's break this down. 

the [mix](https://docs.seqera.io/nextflow/reference/operator#mix) in `ch_multiqc_files.mix` is a nextflow operator that emits items from two or more channels into a single output channel. Basically, we are collecting all compatible MultiQC files into one channel.

Then, we need to determine which files from FASTQC are compatible with the MultiQC report. Check out the MultiQC documentation for [FASTQC](https://docs.seqera.io/multiqc/modules/fastqc)

<details>
<summary> Can you determine which FASTQC result files are compatible with MultiQC? Reveal solution, here</summary>

![fastqc multiqc files](images/fastqc_mqc_files.png)

Okay, so the `.txt` or `.zip` files are compatible. 

</details>

<br>

Looking back at the `main.nf` process script for `FASTQC` (`launchDir/nf-core-myfirstpipeline/modules/nf-core/fastqc/main.nf`):

![fastqc main.nf](images/fastqc_main.png)

We see that the `zip` file is emitted. That is why `FASTQC_RAW.out.zip` is added after `ch_multiqc_files.mix`

But then why the following: `.map{ _meta, file -> file }`?

The [map](https://docs.seqera.io/nextflow/reference/operator#map) operator allows you to reorganize the structure of a channel. The `FASTQC_RAW.out.zip` channel is a tuple containing the metadata, `val(meta)` and the output file, `path("*.zip")`. 

`.map{ _meta, file -> file }` is accessing this channel and transforming the channel so that we only grab the file output `_meta, file > file`. MultiQC expects only the file, not the metadata. 

Why `_meta` and `file`? Well, it's intuitive, but it's not necessary. We could have used: `.map {x, y > y }` and it would have worked the same. Because `_meta` (or `x`) and `file` (or `y`) are representing the first (`val(meta)`) and second (`path("*.zip")`) elements of the tuple, respectively. 

Lastly `_meta` or `meta` works fine as well, however, underscore (`_`) in front of a variable is Groovy best coding practice and is used as a special identifier to mark intentionally unused variables. 

To put it all together, this:

`ch_multiqc_files = ch_multiqc_files.mix(FASTQC_RAW.out.zip.map{ _meta, file -> file })`

Captures the compatible output file from FASTQC for integration into the MultiQC report. We will capture various other outputs from other modules in a similar manner, taking the general form of:

`ch_multiqc_files = ch_multiqc_files.mix(MODULE.out.emitChannel.map{ _meta, file -> file })`

Recall that we added module aliases for `FASTQC`, `FASTQC_RAW` and `FASTQC_TRIMMED`. We previously updated the `ch_multiqc_files` for the `FASTQC_RAW` module but we still need to capture this file output from the `FASTQC_TRIMMED` channel for our MultiQC report. 

Locate the `FASTQC_TRIMMED` module in our pipeline workflow script (`launchDir/nf-core-myfirstpipeline/workflows/myfirstpipeline.nf`) and add the following line below the module declaration:

```
ch_multiqc_files = ch_multiqc_files.mix(FASTQC_TRIMMED.out.zip.map{ _meta, file -> file })
```

![fastqc trimmed mqc](images/fastqc_trimmed_mqc.png)

Now the `FASTQC` outputs from the raw and trimmed reads are captured within the `ch_multiqc_files` channel.

### FASTP MultiQC

Check out the MultiQC documentation for [FASTP](https://docs.seqera.io/multiqc/modules/fastp)

<details>
<summary> Can you determine which FASTP result files are compatible with MultiQC? Reveal solution, here</summary>

![fastp multiqc files](images/fastp_mqc_files.png)

The `.json` file is compatible. 

</details>

<br>

Recall our `main.nf` process script for `FASTP` (`launchDir/nf-core-myfirstpipeline/modules/nf-core/fastp/main.nf`):

![fastp main.nf](images/fastp_main.png)

Meaning, the general MultiQC channel:

`ch_multiqc_files = ch_multiqc_files.mix(MODULE.out.emitChannel.map{ _meta, file -> file })`
 
Should take the form of: 

```
ch_multiqc_files = ch_multiqc_files.mix(FASTP.out.json.map{ _meta, file -> file })
```

for the `FASTP` module.

Place this in your `launchDir/nf-core-myfirstpipeline/workflows/myfirstpipeline.nf` script as follows:

![fastp multiqc](images/fastp_multiqc.png)


### SAMTOOLS MultiQC

Check out the MultiQC documentation for [SAMTOOLS](https://docs.seqera.io/multiqc/modules/samtools)

<details>
<summary> Can you determine which SAMTOOLS result files are compatible with MultiQC? Reveal solution, here</summary>

![samtools multiqc files](images/samtools_mqc_files.png)

The `stats`, `flagstat`, and `idxstats` files.

</details>

<br>

Recall that our samtools tools are embedded within our `BAM_SORT_STATS_SAMTOOLS` subworkflow (`launchDir/nf-core-myfirstpipeline/subworkflows/nf-core/bam_sort_stats_samtools/main.nf`): 

![bam_sss subworkflow](images/bsss_swf.png)

Which the channel outputs were extracted from the`BAM_STATS_SAMTOOLS` subworkflow (`launchDir/nf-core-myfirstpipeline/subworkflows/nf-core/bam_stats_samtools/main.nf`): 

![bam_sst subworkflow](images/bsst_swf.png)

Which were output from the modules of `SAMTOOLS_STATS`:

![samtools stats](images/samtools_stats_main.png)

`SAMTOOLS_FLAGSTAT`:

![samtools flagstat](images/samtools_flagstat_main.png)

and 

`SAMTOOLS_IDXSTATS`:

![samtools idxstat](images/samtools_idxstats_main.png)



The general MultiQC channel:

`ch_multiqc_files = ch_multiqc_files.mix(MODULE.out.emitChannel.map{ _meta, file -> file })`
 
Should take the form of: 

```
ch_multiqc_files = ch_multiqc_files.mix(BAM_SORT_STATS_SAMTOOLS.out.stats.map{ _meta, file -> file })
ch_multiqc_files = ch_multiqc_files.mix(BAM_SORT_STATS_SAMTOOLS.out.flagstat.map{ _meta, file -> file })
ch_multiqc_files = ch_multiqc_files.mix(BAM_SORT_STATS_SAMTOOLS.out.idxstats.map{ _meta, file -> file })
```
for the aforementioned modules.

Place this in your `launchDir/nf-core-myfirstpipeline/workflows/myfirstpipeline.nf` script, just after the `BAM_SORT_STATS_SAMTOOLS` subworkflow, as follows:

![bam sort stats samtools multiqc](images/bsss_multiqc.png)

<br>

That's all we need to do (for now)! If you scroll to the end of the workflows pipeline script (`launchDir/nf-core-myfirstpipeline/workflows/myfirstpipeline.nf`), you will see the `MULTIQC` module is already set up and ready to go from when we first created our pipeline via the nf-core CLI: 

![multiqc module](images/multiqc_module.png)

All we needed to do was capture our file outputs into the `ch_multiqc_files` channel. 

Now, test out the pipeline and let's take a look at the MultiQC report:

From the `launchDir`, `/workspaces/mdhhs_nextflow_training/`, download the sample:

```
bash sample_download.sh
```

Create the `samplesheet.csv` file

```
python3 fastq_dir_to_samplesheet.py reads/ samplesheet.csv
```

Run the pipeline:

```
bash run_nextflow_analysis.sh
```

Download the `MULTIQC` report:

![multiqc download](images/multiqc_download.png)


And observe it. There is one issue with the report and one slight issue that is more related to organization. Can you find out what is wrong?

<details>
<summary> Reveal solution, here</summary>

- There are only 2 file outputs from `FASTQC` even though we are expecting 4, 2 from `FASTQC_RAW` and 2 from `FASTQC_TRIMMED`
- The order of the ouputs organized within the report is off-putting. We'd much prefer:
    - FASTQC
    - FASTP
    - SAMTOOLS 

Let's fix these issues in part II.

</details>

<br>


# Part II. Alter workflow to accommodate FASTQC module aliases and fix MULTIQC organization

### Incorporate module aliases from FASTQC into the MULTIQC report

Notice in the FASTQC section of the report:

![fastqc multiqc](images/fastqc_multiqc.png)

That the current sample names are `SRR39817210_1` and `SRR39817210_2`. This is an issue, because although we separated the `FASTQC` module aliases in separate output directories in our results:

![fastqc results](images/fastqc_results.png)

The naming scheme is similar enough that they can't be differentiated within the `MULTIQC` report. Let's remedy this.

Open the `FASTQC` main.nf process script file (`launchDir/nf-core-myfirstpipeline/modules/nf-core/fastqc/main.nf`).

Within the `input:` block, add the following line:

```
val qc_type
```

And within the `script:` block, alter the `def old_new_pairs` argument line as follows:

```
def old_new_pairs = reads instanceof Path || reads.size() == 1 ? [[reads, "${prefix}_${qc_type}.${reads.extension}"]] : reads.withIndex().collect { entry, index -> [entry, "${prefix}_${qc_type}_${index + 1}.${entry.extension}"] }
```

![fastqc main edits](images/fastqc_main_edits.png)


Save the file

```
Ctrl + s
```
<br>

Open the workflows pipeline script (`launchDir/nf-core-myfirstpipeline/workflows/myfirstpipeline.nf`).

Alter the `FASTQC_RAW` module declaration as follows:

```
FASTQC_RAW(
    ch_samplesheet, 
    'raw'
)
```

And alter the `FASTQC_TRIMMED` module declaration as follows:

```
FASTQC_TRIMMED(
    ch_trimmed_reads,
    'trimmed'
)
```

![fastqc workflow edits](images/fastqc_workflow_edits.png)

Why quotes around `'raw'` and `'trimmed'`? Because `'raw'` and `'trimmed'` is interpretted as string literal in Nextflow/Groovy.

For example, you're passing the literal text `'raw'` as the second input into your `FASTQC_RAW` module. Inside the `FASTQC_RAW` module, qc_type receives the value "raw", meaning, the nextflow variable `${qc_type}` ouputs `raw` when we run our script. 


Save the file

```
Ctrl + s
```

### Reorganize MULTIQC report

Recall the snapshot of the `MULTIQC` module within the pipeline workflow script from earlier?:

![multiqc import config](images/multiqc_import_config.png)

That purple box is showing the addition of a config file. This happens to be present by default as a result of creating our pipeline with nf-core CLI. This file, `multiqc_config.yml`, is located in the `assets/` directory (`launchDir/nf-core-myfirstpipeline/assets/`):

![multiqc assets config](images/assets_mutliqc_config.png)

and can be used to reorder the results displayed in our `MULTIQC` report.

Add the following lines to the `multiqc_config.yml` file:

```
module_order:
  - fastqc
  - fastp
  - samtools
```

![multiqc config edits](images/multiqc_config_edits.png)

Save the file:

```
Ctrl + s
```

Okay, we should be set! 

### Re-run the pipeline

Delete the `results/` directory to get rid of the former `FASTQC` output files:

```
rm -rf results/
```

And then re-run the pipeline:

```
bash run_nextflow_analysis.sh
```

Notice how the outputs from `FASTQC` have changed according to our new naming scheme:

![fastqc ouputs](images/fastqc_output.png)

And if we download the `MULTIQC` report again:

![multiqc report final](images/multiqc_report_final.png)

Notice how the order of the report changed and we now see 4 file summaries within the `FASTQC` section of the `MULTIQC` report.

Congratulations! This concludes the building of our pipeline, from pipeline creation with nf-core CLI, to the incorporation of various modules and subworkflows part of a simple bioinformatics workflow, and finally, the aggregation of results into a `MULTIQC` report. 

Recall in `tutorial_1` we obtained a pre-built nf-core nextflow pipeline. Well, continue with `Part III` in this tutorial to learn how to obtain a CDC-built nextflow pipeline from GitHub and troubleshoot an analysis. 

<br>

# Part III: Downloading, Running, and Troubleshooting a CDC Nextflow Pipeline

Only nf-core community-approved pipelines are stored on nf-core. But, you can also obtain nextflow pipelines from GitHub. And they do not have to abide by nf-core standards. For example, the CDC has created plenty of pipelines that are useful to the public health community. 

Let's take [MIRA-NF](https://github.com/CDCgov/MIRA-NF) as an example. This pipeline can be used for influenza, SARS-CoV-2, or RSV analysis and accepts Illumina and ONT data. First, return to the `launchDir` and make a new directory call `mira_test` and change into that directory:

```
cd /workspaces/mdhhs_nextflow_training
mkdir mira_test
cd mira_test
```

![mkdir mira_test](images/mira_mkdir.png)

Now, git clone the repository. If you navigate to the MIRA-NF GitHub repository link, above, you can select the following items in order to copy the MIRA-NF URL:

![mira url](images/mira_url.png)

On your codespace terminal, enter the following:

```
git clone -b v2.2.1 https://github.com/CDCgov/Mira-nf.git 
```

Where you can paste the URL you copied from the MIRA-NF GitHub repository after "git clone". I also added the branch flag (`-b`) to specify the release we want to clone. You can find releases on the right panel of the GitHub repository: 

![mira release](images/pipeline_releases.png)

You should see messages indicating that the clone is occurring. And once complete, you should see the repository present on your Codespace VM:

```
ls Mira-nf
```

![mira clone](images/mira_clone.png)


As typical of most nextflow pipelines, you will notice much of the same files and directories in this pipeline as previously encountered. 

Enter the following command to run a built-in test of the pipeline:

```
nextflow run Mira-nf/main.nf \
    -profile docker \
    --e 'Flu-Illumina' \
    --input Mira-nf/tests/test_data/flu_wgs_illumina/samplesheet.csv \
    --outdir results/ \
    --runpath Mira-nf/tests/test_data/flu_wgs_illumina/
```

<br>

> [!NOTE] <br>
> We did not go through and make the sample sheet and obtain FASTQ files because Mira has a built-in test. <br>
> But, do you notice the same main components as mentioned before? <br>
> We see the `nextflow run` command, the path to the `main.nf` file, the `profile` core option, and `input` and `output` parameters <br>
> Plus, a couple of additional inputs that are specific to this pipeline and outlined in the [documentation](https://github.com/CDCgov/MIRA-NF#input-parameters-for-mira-nf-workflows) <br>

<br>

![mira error](images/mira_error.png)

Ooo man, we have an error! This one does not seem as intuitive as other errors we have experienced. <br>

And this is a problem with nextflow, at times, when it comes to error reporting. However, when this occurs, one of this first things I do to troubleshoot the error is to check if someone else has already experienced this error before and reported it as an issue on the GitHub repo. So let's see! <br>

Naviate back to the CDC's Mira [GitHub repo](https://github.com/CDCgov/Mira-nf) and select the `Issues` tab:

![GitHub issues](images/git_issue.png)

This is where folks document issues they experience when trying to use a pipeline. Discussions on error resolution with the authors of the pipeline can be seen here. In the search bar, search the following error we recieved: <br>

`ERROR ~ Config parsing failed`

![GitHub issue search](images/issue_search.png)

Select on the first option. And if we search and scroll on this particular [issue page](https://github.com/CDCgov/Mira-nf/issues/189):

![GitHub issue resolution](images/issue_resolution.png)

We see that the original issue was resolved with `export NXF_SYNTAX_PARSER=v1` and that the exact error we just encountered was also documented within this issue showing a similar method for issue resolution. <br>

This may be a good time to introduce nextflow's [strict syntax](https://docs.seqera.io/nextflow/strict-syntax). Recall that Nextflow is a programming language built on [Groovy](https://training.nextflow.io/latest/side_quests/essential_scripting_patterns/), a superset of Java. Now, as nextflow transitions from it's legacy parser to the strict parser, the strict parser only allows for a subset of Groovy syntax for building pipelines in nextflow. <br>

The gist of it is that in Nextflow version 26.04 and later, the strict sytax parser (v2) is turned on by default, and has updated rules as to what syntax is allowed when building nextflow pipleines.  

The workaround solution, which is provided in the [strict syntax](https://docs.seqera.io/nextflow/strict-syntax) documentation (and from the GitHub issue resolution) is to enable nextflow's legacy syntax parser as `v1`:

![Nextflow parser](images/nextflow_parser.png)

And we can achieve this by exporting this environmental variable (NXF_SYNTAX_PARSER) in our command line:

```
export NXF_SYNTAX_PARSER=v1
```

![NXF_SYNTAX_PARSER](images/nxf_syntax_parser.png)

Now, try re-running the pipeline as we did before:

```
nextflow run Mira-nf/main.nf \
    -profile docker \
    --e 'Flu-Illumina' \
    --input Mira-nf/tests/test_data/flu_wgs_illumina/samplesheet.csv \
    --outdir results/ \
    --runpath Mira-nf/tests/test_data/flu_wgs_illumina/
```

![mira rerun](images/mira_rerun.png)


Success!

![mira success](images/mira_success.png)

<br>

We will not cover the intricacies of CDC's Mira nextflow pipeline. The point of `Part III` was to:
1. Demonstrate the ease of obtaining (via `git clone`) and starting a freely available nextflow pipeline (from the public health community) that is not from nf-core 
2. Bringing your attention to a very recent syntax change in Nextflow that needs careful evaluation when using nextflow and community pipelines
    - Ask yourself, which nextflow version am I using and does this pipeline abide to strict nextflow syntax?

You may hear terminology such as "refactoring" nextflow pipelines. This means editing current pipelines (typically older pipelines built in Nextflow versions <26.04) so that they stay up-to-date and compatible with updated versions of nextflow, including abiding to strict syntax. Because as you can see from the [strict syntax](https://docs.seqera.io/nextflow/strict-syntax) documentation, eventually the "NXF_SYNTAX_PARSER=v1" option will be phased out in later versions of nextflow. 

![Nextflow parser warning](images/nextflow_parser_warning.png)

I'm emphazing this because this change is relatively new (Nextflow 26.04 was released in April of 2026). And as your explore nextflow and public health nextflow pipelines, you have to keep this detail in mind.  

To use public health pipelines that aren't refactored yet, your options are:
1) Downgrade your nextflow version where syntax parser is v1 by default
2) export NXF_SYNTAX_PARSER=v1 while it's still available as an option in Nextflow v26.04

# Challenge: Migrating to workflow outputs

Navigate to the GitHub repo for the nextflow tutorial, [here](https://github.com/JLC2141/mdhhs_nextflow_training/tree/tutorial_6_challenge).

If you're relaunching your codespace, launch the `tutorial_6_challenge` branch to have all progress made prior in tutorial 6 so that you can jump directly into this challenge. 

![Challenge branch](images/challenge_branch.png)

At the end of tutorial 6, we learned about a new update in recent versions of Nextflow, aka [strict syntax](https://docs.seqera.io/nextflow/strict-syntax), and how that may affect your ability to run previously created nextflow pipelines. Again, nextflow was built on Groovy, a superset of Java, and the strict syntax places new restrictions on how you can build nextflow pipelines. The nice thing is that if you use (up-to-date versions of) the nf-core CLI to build your nextflow pipelines, it will abide by strict syntax principles.

Along with the strict syxtax parser, nextflow is continuously updating in other ways, and we'll cover another one of those aspects in this final challenge. When we built this pipeline, we made use of the `publishDir` directive to organize our results directory. However, recent updates in nextflow are migrating to [workflow outputs](https://docs.seqera.io/nextflow/tutorials/workflow-outputs), and the `publishDir` directive will be phased out in future versions of nextflow.

So for this challenge, let's migrate our workflow outputs!

This will occur in 4 main steps:
1) Delete any occurences of `publishDir` and its associated contents.
2) Ensure `emit` originates from your module all the way to your main "main.nf" file where the unnamed `workflow` block resides.
    - **For all outputs part of each module**
3) Place the `publish:` and `output` blocks within the main "main.nf" file to finalize and organize output directory structure.
4) Ensure that your `nextflow.config` file contains global settings for `outputDir` and `workflow.output.mode`

### Remove any traces of publishDir

<br>

<details>
<summary> Can you recall where our `publishDir` directive was placed? Reveal solution, here</summary>

In the `modules.config` file:

`launchDir/nf-core-myfirstpipeline/conf/module.config`

</details>

<br>


Open the `modules.config` via the file explorer and remove any traces of `publishDir` and its associated contents:

![publishDir before](images/publishdir_before.png)


The `ext.args` lines can remain. Your `modules.config` file should now look as follows:


![publishDir after](images/publishdir_after.png)

Save the file

```
Ctrl + S
```

### Add all workflow outputs to emit: block in the workflow script

Recall the channel inception we've encountered to pull results from a module > workflow or from a module > subworkflow > workflow via the `emit:` block? Well, we will continue that organization within our `workflows/myfirstpipeline.nf` file. 

Open this file via the file explorer:

![workflows before](images/workflows_before.png)

And add the following within the `emit:` block:

```
// Channels published by the myfirstpipeline.nf workflow (see the `output` block in main.nf)
fastqc_raw     = FASTQC_RAW.out.html.mix(FASTQC_RAW.out.zip)
readitandkeep  = READITANDKEEP.out.scrubbed_reads.mix(READITANDKEEP.out.scrubbed_results)
fastp          = FASTP.out.trimmed_reads.mix(FASTP.out.json, FASTP.out.html, FASTP.out.log, FASTP.out.reads_fail, FASTP.out.reads_merged)
fastqc_trimmed = FASTQC_TRIMMED.out.html.mix(FASTQC_TRIMMED.out.zip)
aligner_index  = ch_index
aligner_files  = ch_aligner_files
samtools       = BAM_SORT_STATS_SAMTOOLS.out.bam.mix(
                 BAM_SORT_STATS_SAMTOOLS.out.index,
                 BAM_SORT_STATS_SAMTOOLS.out.stats,
                 BAM_SORT_STATS_SAMTOOLS.out.flagstat,
                 BAM_SORT_STATS_SAMTOOLS.out.idxstats,
                 SAMTOOLS_DEPTH.out.tsv
                )
coverageplot   = COVERAGEPLOT.out.pdf
multiqc        = MULTIQC.out.report.mix(MULTIQC.out.data, MULTIQC.out.plots)
```

![workflows after](images/workflows_after.png)

I would like to point out one main difference between how we originally set up our results directory via `publishDir` and how we've updated it here via the `emit:` block. Do you notice it?

<br>

<details>
<summary> Reveal solution, here</summary>

Every single result output from each module/subworkflow is explicitly stated. 

</details>

<br>

Take the `FASTP` module, for example. In our previously established pipeline, `FASTP` within the `myfirstpipeline.nf` workflow looked as follows:

![fastp workflow](images/fastp_workflow.png)

And the `FASTP` module within `/conf/modules.config` looked as follows:

![fastp config](images/fastp_config.png)

So, the `FASTP` module outputs were not explicitly stated but still populated within our results directory in `launchDir/results/fastp` upon pipeline completion.

Let's take a look at the `main.nf` process script file for the `FASTP` module again: 

![fastp outputs](images/fastp_outputs.png)

Here, 6 ouputs are declared, 3 non-optional (`json`, `html`, and `log`) and 3 optional (`trimmed_reads`, `reads_fail`, and `reads_merged`). Regardless of optional output, all potential outputs part of the `FASTP` module contained within the `output:` block are declared in the `emit:` block within our workflow script (`launchDir/nf-core-myfirstpipeline/workflows/myfirstpipeline.nf`):

![fastp emit](images/fastp_emit.png)

**Hint: it may be a good time to check the rest of your modules to make sure that all outputs are declared with the `emit:` option.**

<br>

I want to cover two additional aspects that you may notice within this code that you just added.

1) The [`.mix`](https://docs.seqera.io/nextflow/reference/operator#mix) operator

This operator collects channels and emits them as one output. This is purely for organizational purposes. You'll notice that a `.mix` operator was used to collect all workflow outputs on a per module (or per subworkflow basis). We could have declared one output per channel. Taking the `FASTP` module example:

```
fastp_trimmed_reads  = FASTP.out.trimmed_reads
fastp_json           = FASTP.out.json
fastp_html           = FASTP.out.html
fastp_log            = FASTP.out.log
fastp_reads_fail     = FASTP.out.reads_fail
fastp_reads_merged   = FASTP.out.reads_merged

Instead of: 

fastp                = FASTP.out.trimmed_reads.mix(FASTP.out.json, FASTP.out.html, FASTP.out.log, FASTP.out.reads_fail, FASTP.out.reads_merged)
```

However, collecting all results into one channel will make the subsequent steps needed to complete workflow output migration much easier and tidier. 

2) What is `aligner_index` and `aligner_files`!?


### Define aligner_index and aligner_files for both alignment tools within the workflow script

Recall that we placed a parameter within our pipeline to choose between `BOWTIE2` and `BWAMEM2` for our aligner. 

Well, the following lines in the `emit:` block we just edited: 

```
aligner_index  = ch_index
aligner_files  = ch_aligner_files
```

Account for the outputs from either of these modules. 

Scroll up in the workflow script (`launchDir/nf-core-myfirstpipeline/workflows/myfirstpipeline.nf`) and locate the `if-else` statement for aligner-tool choice:

![aligners before](images/aligners_before.png)

The `ch_index` (blue arrows) was established in prior work during our pipeline build. The `main.nf` process scripts for both `BOWTIE2_BUILD`:

![bowtie2 build output](images/bowtie2_build_output.png)

And `BWAMEM2_INDEX`: 

![bwamem index output](images/bwamem_index_output.png)

only have 1 output, so the `ch_index` channel already captures all of the outputs from these modules. 

<br >

Now, for `BOWTIE2_ALIGN`and `BWAMEM2_MEM`, our previously established `ch_aligned_bam` file only captured the `BAM` file output. We need to capture all possible outputs from these modules. Add the following at the first green arrow (3 images, above) under `BOWTIE2_ALIGN`: 

```
ch_aligner_files = BOWTIE2_ALIGN.out.bam
    .mix(
        BOWTIE2_ALIGN.out.sam,
        BOWTIE2_ALIGN.out.cram,
        BOWTIE2_ALIGN.out.csi,
        BOWTIE2_ALIGN.out.crai,
        BOWTIE2_ALIGN.out.log,
        BOWTIE2_ALIGN.out.fastq
)
```
And add the following at the second green arrow (3 images, above) under `BWAMEM2_MEM`: 

```
ch_aligner_files = BWAMEM2_MEM.out.bam
    .mix(
        BWAMEM2_MEM.out.sam,
        BWAMEM2_MEM.out.cram,
        BWAMEM2_MEM.out.csi,
        BWAMEM2_MEM.out.crai
)
```

![aligners after](images/aligners_after.png)

Notice how `ch_aligner_files` captures all outputs from `BOWTIE2_ALIGN`:

![bowtie2 outputs](images/bowtie2_outputs.png)


and `BWAMEM2_MEM`: 

![bwamem2 outputs](images/bwamem2_outputs.png)

> [!NOTE]
> Output channel names post-processing for both BOWTIE2 and BWAMEM2 should be the same.  <br>
> Only 1 of these tool is used during analysis, so similar channels names ensures and simplifies capturing outputs. <br>

And these channels are finally renamed within the `emit:` block of the workflow script:

![aligner outputs](images/aligner_outputs.png)

Save the file

```
Ctrl + S
```

Think of the `emit:` block in this file as collecting all possible outputs and using the `.mix` operator helps organize all of these outputs into one unique channel on a module/subworkflow basis. Other channels are still useful within the workflow, like `ch_align_bam`, since they are required input into subsequent modules/subworkflows, but `ch_align_bam` is not needed in the `emit:` block. The `BAM` file is redundantly captured in the `aligner_files` channel part of the `emit:` block. 

### Edit the "main" main.nf file 

**Edit the NF_COREMYFIRSTPIPELINE workflow**

The last inception pull occurs here in the `main.nf` file.

The nf-core template provided a `workflow NFCORE_MYFIRSTPIPELINE` declaration. We will keep this section, as it provides flexibility if we ever wanted to add another workflow to this pipeline within the `launchDir/nf-core-myfirstpipeline/workflows/` directory. But, this tutorial series does not cover the details of this. 

However, maintaining this nf-core template organization does create one additional step for us. We have to add additional lines to the `emit:` block for our `MYFIRSTPIPELINE` workflow defined in `launchDir/nf-core-myfirstpipeline/workflows/myfirstpipeline.nf`.

Open the `main.nf` file located in `launchDir/nf-core-myfirstpipeline/main.nf`. Within the `emit:` block for the `workflow NFCORE_MYFIRSTPIPELINE`:

![main.nf before 1](images/main.nf_before_1.png)

Add the following lines (green arrow):

```
fastqc_raw     = MYFIRSTPIPELINE.out.fastqc_raw
readitandkeep  = MYFIRSTPIPELINE.out.readitandkeep
fastp          = MYFIRSTPIPELINE.out.fastp
fastqc_trimmed = MYFIRSTPIPELINE.out.fastqc_trimmed
aligner_index  = MYFIRSTPIPELINE.out.aligner_index
aligner_files  = MYFIRSTPIPELINE.out.aligner_files
samtools       = MYFIRSTPIPELINE.out.samtools
coverageplot   = MYFIRSTPIPELINE.out.coverageplot
multiqc        = MYFIRSTPIPELINE.out.multiqc
```

Which, if you notice, are the channel names we just emitted from the `nf-core-myfirstpipeline/workflows/myfirstpipeline.nf` script. 

![main.nf after 1](images/main.nf_after_1.png)

**Edit the unnamed workflow**

Then, within the unnamed `workflow` block within the `launchDir/nf-core-myfirstpipeline/main.nf:

![main.nf before 2](images/main.nf_before_2.png)

Add the following lines (green arrow):

```
publish:
fastqc_raw     = NFCORE_MYFIRSTPIPELINE.out.fastqc_raw
readitandkeep  = NFCORE_MYFIRSTPIPELINE.out.readitandkeep
fastp          = NFCORE_MYFIRSTPIPELINE.out.fastp
fastqc_trimmed = NFCORE_MYFIRSTPIPELINE.out.fastqc_trimmed
aligner_index  = NFCORE_MYFIRSTPIPELINE.out.aligner_index
aligner_files  = NFCORE_MYFIRSTPIPELINE.out.aligner_files
samtools       = NFCORE_MYFIRSTPIPELINE.out.samtools
coverageplot   = NFCORE_MYFIRSTPIPELINE.out.coverageplot
multiqc        = NFCORE_MYFIRSTPIPELINE.out.multiqc
```

![main.nf after 2](images/main.nf_after_2.png)

> [!NOTE]
> The publish block is contained within the curly bracket, as part of the unnamed workflow.

The `publish:` block is one of the newest additions part of the workflow output migration. Think of this as the final capture of every channel part of your workflow.

**The `publish:` block is only allowed in the unnamed `workflow` block in the `main.nf` file**  

In addition, notice how the use of the `.mix` channel to organize all outputs part of a module/subworkflow now shows its utility. We would otherwise need to declare every single channel, separately, which would be tedious and make the code less readable.   

The second newest addition part of the workflow output migration is the `output` block. Just under the `publish:` block:

![output block before](images/output_block_before.png)

Add the following lines:

```
/*
    WORKFLOW OUTPUTS
    Replaces the publishDir rules previously defined in conf/modules.config.
*/
output {
    fastqc_raw {
        path 'fastqc_raw'
    }
    readitandkeep {
        path 'readitandkeep'
    }
    fastp {
        path 'fastp'
    }
    fastqc_trimmed {
        path 'fastqc_trimmed'
    }
    aligner_index {
        path params.bowtie2_aligner ? 'bowtie2' : 'bwamem2'
    }
    aligner_files {
        path params.bowtie2_aligner ? 'bowtie2/bam_file' : 'bwamem2/bam_file'
    }
    samtools {
        path 'samtools'
    }
    coverageplot {
        path 'coverageplot'
    }
    multiqc {
        path 'multiqc'
    }
}
```

![output block after](images/output_block_after.png)

> [!NOTE]
> The output block is self-contained and declared after closure of of the unnamed workflow.


The `output` block is defining the organization your results directory, named via the `--outdir` parameter (Recall that we used `--outdir results`). This `output` block replaces the previous way we organized our output directory via the `publishDir` directive. 

> [!NOTE]
> Each output assigned in the publish: section must be declared in the output block, and vice versa.

Save the file

```
Ctrl + S
```

### Ensure nextflow.config contains outputDir and workflow.output.mode

These should already be in your `nextflow.config` file but if they are not, then add the following lines (just after the `params { }` block) to your `launchDir/nf-core-myfirstpipeline/nextflow.config` file:

```
// Backwards compatibility for publishDir syntax
outputDir = params.outdir
workflow.output.mode = params.publish_dir_mode
```

Where your `params.publish_dir_mode` is `copy`.

Save the file

```
Ctrl + S
```

###  Run the pipeline

From the `launchDir`, `/workspaces/mdhhs_nextflow_training/`, download the sample:

```
bash sample_download.sh
```

Create the `samplesheet.csv` file

```
python3 fastq_dir_to_samplesheet.py reads/ samplesheet.csv
```

Run the pipeline:

```
bash run_nextflow_analysis.sh
```

### Resolve issue 

Noooooo! We encountered an error. 

![error](images/error.png)

It states: "...No such property: scrubbed_reads..."

We can figure this out! Although the error is not particularly helpful, let's locate where we defined `scrubbed_reads`:

![scrubbed reads emit](images/scrubbedreads_emit.png)

That's right. It was within the `emit:` block of our `launchDir/nf-core-myfirstpipeline/workflows/myfirstpipeline.nf` script. Can you recall the hint that I mentioned earlier?

<br>

<details>
<summary> Reveal solution, here</summary>

**Hint: it may be a good time to check the rest of your modules to make sure that all outputs are declared with the `emit:` option.**

Let's check the `main.nf` process script file for the `READITANDKEEP` module.

</details>

<br>

Open the `main.nf` file for `READITANDKEEP` located in `launchDir/nf-core-myfirstpipeline/modules/local/readitandkeep/main.nf`

![missing emit](images/missing_emit.png)

Ahhh, there it is! The `output:` for the reads and results are both missing the `emit:` declarations. Edit your file so the outputs look as follows:

```
tuple val(meta), path('*.fastq.gz') , emit: scrubbed_reads
path('*_scrubbed_results.txt')      , emit: scrubbed_results
```

![emit present](images/emit_present.png)

We are now successfully emitting the outputs from the `READITANDKEEP` module, to the `myfirstpipeline.nf` workflow script.

### Re-run pipeline 

Return to the `launchDir`, `/workspaces/mdhhs_nextflow_training/`, on your terminal and run the pipeline:

```
bash run_nextflow_analysis.sh
```

Awesome! The pipeline succeeded and our `results/` directory is organized as expected:

![pipeline complete](images/pipeline_complete.png)

Great job! You have now successfully migrated workflow outputs with standards expected in newer (>= v25.10) versions of nextflow. At some point, `publishDir` will be phased out so it is best to keep up-to-date with best practices in the newest versions of nextflow. 

The key takeaways for workflow output migration are:
1) All outputs need to be declared for a module/subworkflow, preferably in a channel collecting all outputs via the `mix` operator, regardless of optional or non-optional
2) Channels need to be emitted all the way to the "main" `main.nf` file (`launchDir/nf-core-myfirstpipeline/main.nf`) containing an unnamed `workflow` block 
    - emit output flow: module > subworkflow > pipleline workflow > main.nf  
3) Within the "main" `main.nf` file, both the `publish:` and `output` blocks work together to finalize results directory outputs and organization. 

Congratulations on completing this tutorial series! I wish you continued success on your nextflowifying journey. 

# Extra resources

- Addtional nextflow trainings
    - https://training.nextflow.io/latest/
    - Created by the developers of Nextflow
- Nextflow youtube channel
    - https://www.youtube.com/@Nextflow
- Nextflow slack channel
    - [Join here](https://www.google.com/url?sa=t&source=web&rct=j&opi=89978449&url=CAESZgHEIkXXLk86TfY8_61USAB-075Cym7xmwxeFApNyr2Tztlf03esPL1T9hhlHmalTdxL2wKzvbXYdFoWJ_E_aX30b6-SnU6ANQm6I4015H_5MFVnCWMSK3hVTlynJgnYf8l8w5eiwg&ved=2ahUKEwj3laSdzo-YAxV0GoAAHfWtLOIQFnoECA8QAQ&uoh=2&usg=AOvVaw2GiPr6_cRn66ImFBo8vEUE)
- Other resources for getting help with Nextflow
    - https://training.nextflow.io/latest/help/
- CDC, SPHL, and nf-core nextflow GitHub repositories
    - CDC
        - [tbvarpipe](https://github.com/amd-ph-core/tbvarpipe)
        - [PHoeNIx](https://github.com/CDCgov/phoenix)
        - [MIRA](https://github.com/CDCgov/MIRA)
    - SPHL
        - [MDHHS](https://github.com/MDHHS-Bioinformatics?view_as=public)
        - [UPHL-BioNGS](https://github.com/UPHL-BioNGS)
        - [NW-PaGe](https://github.com/NW-PaGe)
        - [Florida BPHL-Molecular](https://github.com/BPHL-Molecular)
    - nf-core
        - [viralrecon](https://github.com/nf-core/viralrecon)
- Container repositories
    - [StaPH-B docker hub](https://hub.docker.com/u/staphb)

