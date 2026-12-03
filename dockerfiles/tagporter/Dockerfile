#######################################################################
#     Basic image
#######################################################################
FROM public.ecr.aws/smaht-dac/base-ubuntu2204-py312:0.0.1

LABEL maintainers="Alexander Veit (alexander_veit@hms.harvard.edu)"

#######################################################################
#     General updates & installing necessary Linux components
#       - libncurses-dev, libbz2-dev, liblzma-dev used by samtools
#######################################################################
RUN apt-get update -y && apt-get install -y \
    locales \
    tabix=1.13+ds-2build1 \
    libncurses-dev=6.3-2ubuntu0.3 \
    libbz2-dev=1.0.8-5ubuntu0.1 \
    liblzma-dev=5.2.5-2ubuntu1.2 \
    --no-install-recommends \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

#######################################################################
#     Setting env
#######################################################################
## Set working directory
WORKDIR /usr/local/bin

## Supporting UTF-8
RUN locale-gen "en_US.UTF-8" && update-locale LC_ALL="en_US.UTF-8"
ENV LC_ALL=en_US.UTF-8

#######################################################################
#     Software
#######################################################################
## TagPorter install
#    pre-built binary, checksum from the release SHA256SUMS file
RUN wget https://github.com/smaht-dac/TagPorter/releases/download/v0.3.0-rc1/tagporter-linux-x86_64 && \
    echo "977d02398763bee3cfe16c411c0ad302189bcedc89b61949f99e79e7c95119ae  tagporter-linux-x86_64" | sha256sum -c - && \
    chmod +x tagporter-linux-x86_64 && \
    ln -s tagporter-linux-x86_64 tagporter

## Samtools install
RUN wget https://github.com/samtools/samtools/releases/download/1.17/samtools-1.17.tar.bz2 && \
    tar -xjf samtools-1.17.tar.bz2 && \
    rm -rf samtools-1.17.tar.bz2

WORKDIR /usr/local/bin/samtools-1.17
RUN ./configure && \
    make

WORKDIR /usr/local/bin/
RUN ln -s samtools-1.17 samtools

#######################################################################
#     Scripts
#######################################################################
## tagporter_ImportReadGroups
COPY tagporter_ImportReadGroups.sh .
RUN chmod +x tagporter_ImportReadGroups.sh

#######################################################################
#     Update env
#######################################################################
ENV PATH=/usr/local/bin/samtools/:$PATH

CMD ["bash"]
