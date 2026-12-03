#!/usr/bin/env bash

# *******************************************
# Import read groups header information from source BAM file.
# Replace SAMPLE and LIBRARY or only SAMPLE across read groups.
# Re-header the aligned BAM file with the modified read groups.
# Transfer tags (default: MM,ML,MN,RG) from source to aligned BAM
# file using TagPorter, which also indexes the output file.
#
# The source BAM file is the unaligned BAM file that
# the reads in the aligned BAM file originate from.
# *******************************************

## Usage
USAGE="Usage: tagporter_ImportReadGroups.sh -i <input_file_bam> -u <source_file_bam> -s <sample_name> [-l <library>] [-g <tags>] [-t <threads>] [-o output_prefix]"

## Default args
tags="MM,ML,MN,RG"
output_prefix="output"
nt=$(nproc)

## Functions
check_args()
{
  arg_names=($@)
  for arg_name in ${arg_names[@]}; do
      [ -z ${!arg_name} ] && \
      echo "Missing Argument <${arg_name}>" 1>&2 && \
      echo $USAGE 1>&2 && \
      exit 1
  done
  return 0
}

## Bash command line definition
while getopts 'i:u:s:l:g:t:o:h' opt; do
  case $opt in
    # Required arguments
    i) input_file_bam=${OPTARG} ;;
    u) source_file_bam=${OPTARG} ;;
    s) sample_name=${OPTARG} ;;
    # Optional arguments
    l) library=${OPTARG} ;;
    g) tags=${OPTARG} ;;
    t) nt=${OPTARG} ;;
    o) output_prefix=${OPTARG} ;;
    ?|h)
      echo $USAGE 1>&2
      exit 1
      ;;
  esac
done
shift $(($OPTIND -1))

## Check arguments
check_args input_file_bam source_file_bam sample_name

# ******************************************
# 1. Build the new header.
# ******************************************
## Collect target header
samtools view --no-PG -H $input_file_bam > TARGET_HEADER || exit 1

## Carry over @PG definitions
samtools view --no-PG -H $source_file_bam | grep "^@PG" >> TARGET_HEADER

## Update @RG and append to target header
if [ ! -z ${library} ]; then
  samtools view --no-PG -H $source_file_bam | grep "^@RG" | \
    sed -e "s/SM:[^\t]*/SM:${sample_name}/" -e "s/LB:[^\t]*/LB:${sample_name}.${library}/" >> TARGET_HEADER
else
  samtools view --no-PG -H $source_file_bam | grep "^@RG" | \
    sed -e "s/SM:[^\t]*/SM:${sample_name}/" >> TARGET_HEADER
fi

# Check SM tag is actually there
# If not, add the tag
awk -v sample_name="$sample_name" '/^@RG/ && !/SM:/ {print $0 "\tSM:" sample_name; next} {print}' TARGET_HEADER > TARGET_HEADER_CHECKED

# ******************************************
# 2. Re-header the aligned BAM file.
# ******************************************
samtools reheader --no-PG TARGET_HEADER_CHECKED $input_file_bam > reheadered.bam || exit 1

# ******************************************
# 3. Transfer tags and index.
#   TagPorter copies the header from the --aln file
#   and creates the <output>.bai index.
# ******************************************
tagporter \
  --aln reheadered.bam \
  --source-bams $source_file_bam \
  --output ${output_prefix}.bam \
  --tags $tags \
  --threads $nt \
  --tmp-folder . || exit 1

rm -f reheadered.bam

# ******************************************
# 4. Check BAM integrity.
# ******************************************
py_script="
import sys, os

def check_EOF(filename):
    EOF_hex = b'\x1f\x8b\x08\x04\x00\x00\x00\x00\x00\xff\x06\x00\x42\x43\x02\x00\x1b\x00\x03\x00\x00\x00\x00\x00\x00\x00\x00\x00'
    size = os.path.getsize(filename)
    fb = open(filename, 'rb')
    fb.seek(size - 28)
    EOF = fb.read(28)
    fb.close()
    if EOF != EOF_hex:
        sys.stderr.write('EOF is missing\n')
        sys.exit(1)
    else:
        sys.stderr.write('EOF is present\n')

check_EOF('${output_prefix}.bam')
"

python -c "$py_script" || exit 1
