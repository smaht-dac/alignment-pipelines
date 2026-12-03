#!/usr/bin/env cwl-runner

cwlVersion: v1.0

class: CommandLineTool

requirements:
  - class: InlineJavascriptRequirement

hints:
  - class: DockerRequirement
    dockerPull: ACCOUNT/tagporter:VERSION

baseCommand: [tagporter_ImportReadGroups.sh]

inputs:
  - id: input_file_bam
    type: File
    inputBinding:
      prefix: -i
    doc: Aligned BAM file to transfer the tags and read groups to.
         Must be sorted by genomic coordinates

  - id: source_file_bam
    type: File
    inputBinding:
      prefix: -u
    doc: Unaligned BAM file with the tags and read group definitions to use

  - id: sample_name
    type: string
    inputBinding:
      prefix: -s
    doc: Name of the sample

  - id: library_id
    type: string
    default: null
    inputBinding:
      prefix: -l
    doc: Identifier for the sequencing library preparation

  - id: tags
    type: string
    default: "MM,ML,MN,RG"
    inputBinding:
      prefix: -g
    doc: Comma-separated list of tags to transfer

  - id: nthreads
    type: int
    default: null
    inputBinding:
      prefix: -t
    doc: Number of threads to use

  - id: output_prefix
    type: string
    default: "output"
    inputBinding:
      prefix: -o

outputs:
  - id: output_file_bam
    type: File
    outputBinding:
      glob: $(inputs.output_prefix + ".bam")
    secondaryFiles:
      - .bai

doc: |
  Import read group definitions ("@RG") from source to aligned BAM file. |
  Replace "SM" or "SM" and "LB" tags in read group definitions. |
  Run TagPorter to transfer tags from source to aligned BAM file. |
  Create associated index file. |
  Aligned BAM file must be sorted by genomic coordinates
