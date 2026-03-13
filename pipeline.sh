# Downloading samples
wget https://ftp.ensembl.org/pub/release-115/fasta/canis_lupus_familiaris/cdna/Canis_lupus_familiaris.ROS_Cfam_1.0.cdna.all.fa.gz #reference
wget -O tumor_1_1.fastq.gz ftp://ftp.sra.ebi.ac.uk/vol1/fastq/ERR992/005/ERR9923005/ERR9923005_1.fastq.gz                         #equivalent for all other samples

# run FastQC
/home/ctools/FastQC/fastqc -o QC data/raw_data/normal_1_1.fastq.gz

# Indexing reference genome
gunzip data/ref/Canis_lupus_familiaris.ROS_Cfam_1.0.cdna.all.fa.gz
bwa index data/ref/Canis_lupus_familiaris.ROS_Cfam_1.0.cdna.all.fa

# mapping
bwa mem -t 20 chosen_transcripts.fa \
 raw_data/tumor_1_1.fastq.gz \
 raw_data/tumor_1_2.fastq.gz  \
 | samtools view -@ 20 -b  \
 | samtools sort -@ 20 -o tumor_1_chosen_transcripts.sorted.bam

# indexing before variant call
samtools faidx data/ref/Canis_lupus_familiaris.ROS_Cfam_1.0.cdna.all.fa
/home/ctools/gatk-4.6.2.0/gatk CreateSequenceDictionary -R Canis_lupus_familiaris.ROS_Cfam_1.0.cdna.all.fa

# add read groups
gatk AddOrReplaceReadGroups I=normal_1_chosen_transcripts.sorted.bam O=normal_1_chosen_transcripts_with_RG.sorted.bam RGLB=lib RGPL=illumina RGPU=1 RGSM=normal_1
gatk AddOrReplaceReadGroups I=tumor_1_chosen_transcripts.sorted.bam O=tumor_1_chosen_transcripts_with_RG.sorted.bam RGLB=lib RGPL=illumina RGPU=1 RGSM=tumor_1

#variant calling
gatk --java-options "-Xmx10g" HaplotypeCaller \
    -R chosen_transcripts.fa \
    -I tumor_1_chosen_transcripts_with_RG.sorted.bam \
    -O tumor_1_chosen_transcripts.gvcf.gz \
    -ERC GVCF

gatk GenotypeGVCFs \
    -R chosen_transcripts.fa \
    -V tumor_1_chosen_transcripts.gvcf.gz \
    -O tumor_1_chosen_transcripts.vcf.gz

# variant filtration
gatk VariantFiltration \
   -V tumor_1_chosen_transcripts.vcf.gz \
   -O tumor_1_chosen_tr_filtered.vcf.gz \
   -filter "DP < 10.0"   --filter-name "DP" \
   -filter "QUAL < 30.0" --filter-name "QUAL30" \
   -filter "MQ < 40.0"   --filter-name "MQ40"
