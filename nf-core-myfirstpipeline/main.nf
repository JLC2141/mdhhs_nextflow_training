#!/usr/bin/env nextflow
/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    nf-core/myfirstpipeline
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    Github : https://github.com/nf-core/myfirstpipeline
    Website: https://nf-co.re/myfirstpipeline
    Slack  : https://nfcore.slack.com/channels/myfirstpipeline
----------------------------------------------------------------------------------------
*/

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    IMPORT FUNCTIONS / MODULES / SUBWORKFLOWS / WORKFLOWS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { MYFIRSTPIPELINE  } from './workflows/myfirstpipeline'
include { PIPELINE_INITIALISATION } from './subworkflows/local/utils_nfcore_myfirstpipeline_pipeline'
include { PIPELINE_COMPLETION     } from './subworkflows/local/utils_nfcore_myfirstpipeline_pipeline'
include { getGenomeAttribute      } from './subworkflows/local/utils_nfcore_myfirstpipeline_pipeline'

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    GENOME PARAMETER VALUES
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

// TODO nf-core: Remove this line if you don't need a FASTA file
//   This is an example of how to use getGenomeAttribute() to fetch parameters
//   from igenomes.config using `--genome`
params.fasta = getGenomeAttribute('fasta')

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    NAMED WORKFLOWS FOR PIPELINE
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

//
// WORKFLOW: Run main analysis pipeline depending on type of input
//
workflow NFCORE_MYFIRSTPIPELINE {

    take:
    samplesheet // channel: samplesheet read in from --input

    main:

    //
    // WORKFLOW: Run pipeline
    //
    MYFIRSTPIPELINE (
        samplesheet,
        params.multiqc_config,
        params.multiqc_logo,
        params.multiqc_methods_description,
        params.outdir,
    )
    emit:
    multiqc_report = MYFIRSTPIPELINE.out.multiqc_report // channel: /path/to/multiqc_report.html
    fastqc_raw     = MYFIRSTPIPELINE.out.fastqc_raw
    readitandkeep  = MYFIRSTPIPELINE.out.readitandkeep
    fastp          = MYFIRSTPIPELINE.out.fastp
    fastqc_trimmed = MYFIRSTPIPELINE.out.fastqc_trimmed
    aligner_index  = MYFIRSTPIPELINE.out.aligner_index
    aligner_files  = MYFIRSTPIPELINE.out.aligner_files
    samtools       = MYFIRSTPIPELINE.out.samtools
    coverageplot   = MYFIRSTPIPELINE.out.coverageplot
    multiqc        = MYFIRSTPIPELINE.out.multiqc
}
/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    RUN MAIN WORKFLOW
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

workflow {

    main:
    //
    // SUBWORKFLOW: Run initialisation tasks
    //
    PIPELINE_INITIALISATION (
        params.version,
        params.validate_params,
        params.monochrome_logs,
        args,
        params.outdir,
        params.input,
        params.help,
        params.help_full,
        params.show_hidden
    )

    //
    // WORKFLOW: Run main workflow
    //
    NFCORE_MYFIRSTPIPELINE (
        PIPELINE_INITIALISATION.out.samplesheet
    )
    //
    // SUBWORKFLOW: Run completion tasks
    //
    PIPELINE_COMPLETION (
        params.email,
        params.email_on_fail,
        params.plaintext_email,
        params.outdir,
        params.monochrome_logs,
        NFCORE_MYFIRSTPIPELINE.out.multiqc_report
    )
    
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
    
}
    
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


/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    THE END
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/
