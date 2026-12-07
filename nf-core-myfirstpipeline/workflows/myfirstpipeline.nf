/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    IMPORT MODULES / SUBWORKFLOWS / FUNCTIONS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/
include { FASTQC as FASTQC_RAW       } from '../modules/nf-core/fastqc/main'
include { READITANDKEEP              } from '../modules/local/readitandkeep/main'
include { FASTP                      } from '../modules/nf-core/fastp/main'
include { FASTQC as FASTQC_TRIMMED   } from '../modules/nf-core/fastqc/main'
include { BWAMEM2_INDEX              } from '../modules/nf-core/bwamem2/index/main'
include { BWAMEM2_MEM                } from '../modules/nf-core/bwamem2/mem/main'
include { BOWTIE2_BUILD              } from '../modules/nf-core/bowtie2/build/main'
include { BOWTIE2_ALIGN              } from '../modules/nf-core/bowtie2/align/main'
include { BAM_SORT_STATS_SAMTOOLS    } from '../subworkflows/nf-core/bam_sort_stats_samtools/main'
include { COVERAGEPLOT               } from '../modules/local/coverageplot/main'
include { SAMTOOLS_DEPTH             } from '../modules/nf-core/samtools/depth/main'
include { MULTIQC                    } from '../modules/nf-core/multiqc/main'
include { paramsSummaryMap           } from 'plugin/nf-schema'
include { paramsSummaryMultiqc       } from '../subworkflows/nf-core/utils_nfcore_pipeline'
include { softwareVersionsToYAML     } from '../subworkflows/nf-core/utils_nfcore_pipeline'
include { methodsDescriptionText     } from '../subworkflows/local/utils_nfcore_myfirstpipeline_pipeline'

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    RUN MAIN WORKFLOW
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

workflow MYFIRSTPIPELINE {

    take:
    ch_samplesheet // channel: samplesheet read in from --input
    multiqc_config
    multiqc_logo
    multiqc_methods_description
    outdir

    main:
    //Check for the existence of a reference file and create a channel
    def ch_reference = channel.value(file(params.reference, checkIfExists: true))
    ch_reference.view()
    
    def ch_versions = channel.empty()
    def ch_multiqc_files = channel.empty()
    //
    // MODULE: Run FastQC on raw reads
    //
    //ch_samplesheet.view()
    FASTQC_RAW(
        ch_samplesheet, 
        'raw'
    )
    ch_multiqc_files = ch_multiqc_files.mix(FASTQC_RAW.out.zip.map{ _meta, file -> file })

    //
    // MODULE: Run readItAndKeep for read scrubbing
    //
    READITANDKEEP(
        ch_samplesheet,
        ch_reference
    )

    //
    // MODULE: Run FASTP read trimming
    //
    FASTP(
        ch_samplesheet,
        false,
        false,
        false
    )
    ch_trimmed_reads = FASTP.out.trimmed_reads
    ch_multiqc_files = ch_multiqc_files.mix(FASTP.out.json.map{ _meta, file -> file })

    //
    // MODULE: Run FASTQC on trimmed reads
    //
    FASTQC_TRIMMED(
        ch_trimmed_reads,
        'trimmed'
    )
    ch_multiqc_files = ch_multiqc_files.mix(FASTQC_TRIMMED.out.zip.map{ _meta, file -> file })

    if( params.bowtie2_aligner ) {
        //
        // MODULE: Run BOWTIE2 to index reference genome
        //
        BOWTIE2_BUILD (
            ch_reference
        )
        ch_index = BOWTIE2_BUILD.out.index
    
        //
        // MODULE: Run BWAMEM2 to align reads to reference genome and output BAM file
        //
        BOWTIE2_ALIGN (
            ch_trimmed_reads,
            ch_index,
            ch_reference,
            false,
            false
        )
        ch_aligned_bam = BOWTIE2_ALIGN.out.bam
        ch_aligner_files = BOWTIE2_ALIGN.out.bam
            .mix(
                BOWTIE2_ALIGN.out.sam,
                BOWTIE2_ALIGN.out.cram,
                BOWTIE2_ALIGN.out.csi,
                BOWTIE2_ALIGN.out.crai,
                BOWTIE2_ALIGN.out.log,
                BOWTIE2_ALIGN.out.fastq
        )
    } else {
        //
        // MODULE: Run BWAMEM2 to index reference genome
        //
        BWAMEM2_INDEX (
            ch_reference
        )
        ch_index = BWAMEM2_INDEX.out.index
    
        //
        // MODULE: Run BWAMEM2 to align reads to reference genome and output BAM file
        //
        BWAMEM2_MEM (
            ch_trimmed_reads,
            ch_index,
            ch_reference,
            false
        )
        ch_aligned_bam = BWAMEM2_MEM.out.bam
        ch_aligner_files = BWAMEM2_MEM.out.bam
            .mix(
                BWAMEM2_MEM.out.sam,
                BWAMEM2_MEM.out.cram,
                BWAMEM2_MEM.out.csi,
                BWAMEM2_MEM.out.crai
        )
    }

    //
    // SUBWORKFLOW: RUN SORT, REINDEX, AND RUN STATS ON BAM FILE
    //
    BAM_SORT_STATS_SAMTOOLS (
        ch_aligned_bam,
        ch_reference
    )
    ch_sorted_bam = BAM_SORT_STATS_SAMTOOLS.out.bam
    ch_multiqc_files = ch_multiqc_files.mix(BAM_SORT_STATS_SAMTOOLS.out.stats.map{ _meta, file -> file })
    ch_multiqc_files = ch_multiqc_files.mix(BAM_SORT_STATS_SAMTOOLS.out.flagstat.map{ _meta, file -> file })
    ch_multiqc_files = ch_multiqc_files.mix(BAM_SORT_STATS_SAMTOOLS.out.idxstats.map{ _meta, file -> file })

    //
    // MODULE: RUN SAMTOOLS DEPTH TO OBTAIN COVERAGE PER SITE
    //
    SAMTOOLS_DEPTH (
        ch_sorted_bam
    )
    ch_coverage = SAMTOOLS_DEPTH.out.tsv

    //
    // MODULE: CREATE COVERAGE PLOT ACROSS GENOME
    //
    COVERAGEPLOT (
        ch_coverage
    )

    //
    // Collate and save software versions
    //
    def topic_versions = channel.topic("versions")
        .distinct()
        .branch { entry ->
            versions_file: entry instanceof Path
            versions_tuple: true
        }

    def topic_versions_string = topic_versions.versions_tuple
        .map { process, tool, version ->
            [ process[process.lastIndexOf(':')+1..-1], "  ${tool}: ${version}" ]
        }
        .groupTuple(by:0)
        .map { process, tool_versions ->
            tool_versions.unique().sort()
            "${process}:\n${tool_versions.join('\n')}"
        }

    def ch_collated_versions = softwareVersionsToYAML(ch_versions.mix(topic_versions.versions_file))
        .mix(topic_versions_string)
        .collectFile(
            storeDir: "${outdir}/pipeline_info",
            name: 'nf_core_'  +  'myfirstpipeline_software_'  + 'mqc_'  + 'versions.yml',
            sort: true,
            newLine: true
        )

    //
    // MODULE: MultiQC
    //
    ch_multiqc_files = ch_multiqc_files.mix(ch_collated_versions)
    def ch_summary_params = paramsSummaryMap(workflow, parameters_schema: "nextflow_schema.json")
    def ch_workflow_summary = channel.value(paramsSummaryMultiqc(ch_summary_params))
    ch_multiqc_files = ch_multiqc_files.mix(ch_workflow_summary.collectFile(name: 'workflow_summary_mqc.yaml'))
    def ch_multiqc_custom_methods_description = multiqc_methods_description
        ? file(multiqc_methods_description, checkIfExists: true)
        : file("${projectDir}/assets/methods_description_template.yml", checkIfExists: true)
    def ch_methods_description = channel.value(methodsDescriptionText(ch_multiqc_custom_methods_description))
    ch_multiqc_files = ch_multiqc_files.mix(ch_methods_description.collectFile(name: 'methods_description_mqc.yaml', sort: true))
    MULTIQC(
        ch_multiqc_files.flatten().collect().map { files ->
            [
                [id: 'myfirstpipeline'],
                files,
                multiqc_config
                    ? file(multiqc_config, checkIfExists: true)
                    : file("${projectDir}/assets/multiqc_config.yml", checkIfExists: true),
                multiqc_logo ? file(multiqc_logo, checkIfExists: true) : [],
                [],
                [],
            ]
        }
    )
    emit:multiqc_report = MULTIQC.out.report.map { _meta, report -> [report] }.toList() // channel: /path/to/multiqc_report.html
    versions       = ch_versions                 // channel: [ path(versions.yml) ]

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
}


/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    THE END
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/
