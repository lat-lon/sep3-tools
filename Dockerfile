# This file is available under the following license:
# under LGPL 2.1 (LICENSE.TXT) Copyright 2023 Torsten Friebe <info@lat-lon.de>
ARG POSTGRES_VERSION=17
ARG POSTGIS_VERSION=3.7

FROM postgis/postgis:${POSTGRES_VERSION}-${POSTGIS_VERSION}

# Fail fast if any command in a pipeline fails.
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG JDK_VERSION=21
ARG POSTGRES_VERSION=17
ARG POSTGIS_VERSION=3.7
ARG BUILD_DATE
ARG VCS_REF
ARG VCS_URL

LABEL maintainer="lat/lon GmbH <info@lat-lon.de" \
    "org.opencontainers.image.description"="sep3 tools" \
	"org.opencontainers.image.licenses"="GNU Lesser General Public License & others" \
	"org.opencontainers.image.url"="https://github.com/lat-lon/sep3-tools" \
	"org.opencontainers.image.created"="${BUILD_DATE}" \
    "org.opencontainers.image.source"="${VCS_URL}" \
    "org.opencontainers.image.revision"="${VCS_REF}" \
	"org.opencontainers.image.vendor"="lat/lon GmbH"

RUN apt-get update -y && \
   apt-get install --no-install-recommends -y postgresql-${POSTGRES_VERSION}-pljava openjdk-${JDK_VERSION}-jdk mdbtools wget unzip

WORKDIR /docker-entrypoint-initdb.d

ENV WBFILENAME=/tmp/Woerterbuch_Austausch_Internet.accdb
ENV DATA_DIR=/docker-entrypoint-initdb.d

RUN wget -O /tmp/sep3examples.zip https://www.lbeg.niedersachsen.de/download/49897 && \
    unzip /tmp/sep3examples.zip -d /tmp && \
    mv "/tmp/Wörterbuch/Woerterbuch_Austausch_Internet.accdb" "$WBFILENAME" && \
    rm /tmp/sep3examples.zip

COPY ./target/sep3-parser-*-jar-with-dependencies.jar /opt/sep3-tools/sep3-parser.jar
COPY ./install_pljava.sh /docker-entrypoint-initdb.d/install_pljava.sh
COPY ./importData.sql /tmp/importData.sql
COPY ./00_dbinfo.sql /tmp/00_dbinfo.sql
COPY ./db-2.properties /tmp/db.properties

RUN sed -i "s|'db-1.properties'|'/tmp/db.properties'|g" /tmp/00_dbinfo.sql

RUN mdb-schema -T Schluesseltypen "$WBFILENAME" postgres > /tmp/Schluesseltypen_create-table.sql
RUN mdb-export "$WBFILENAME" Schluesseltypen > /tmp/Schluesseltypen.csv
RUN mdb-schema -T Woerterbuch "$WBFILENAME" postgres > /tmp/Woerterbuch_create-table.sql
RUN mdb-export -D %F "$WBFILENAME" Woerterbuch > /tmp/Woerterbuch.csv