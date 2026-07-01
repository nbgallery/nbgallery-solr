# --- Stage 1: Download and extract Log4j 2.25.4 ---
FROM alpine:latest AS fetcher

# Install curl and tar
RUN apk add --no-cache curl tar

# Set Log4j version
ENV LOG4J_VERSION=2.25.4

WORKDIR /tmp

# Download official Apache Log4j binaries
RUN curl -sSL \
  "https://archive.apache.org/dist/logging/log4j/${LOG4J_VERSION}/apache-log4j-${LOG4J_VERSION}-bin.tar.gz" -o log4j.tar.gz && tar -xzf log4j.tar.gz

# --- Stage 2: Build the secure Solr Image ---
FROM solr:9.10.1

# Switch to root to swap the system files
USER root

ENV LOG4J_VERSION=2.25.4
WORKDIR /opt/solr/server/lib/ext

# 1. Delete the old version of Log4j jars inside Solr's server library
RUN rm -f log4j-api-*.jar log4j-core-*.jar log4j-slf4j-impl-*.jar log4j-1.2-api-*.jar

# 2. Copy the new 2.25.4 jars from the fetcher stage
COPY --from=fetcher /tmp/apache-log4j-${LOG4J_VERSION}-bin/log4j-api-${LOG4J_VERSION}.jar .
COPY --from=fetcher /tmp/apache-log4j-${LOG4J_VERSION}-bin/log4j-core-${LOG4J_VERSION}.jar .
COPY --from=fetcher /tmp/apache-log4j-${LOG4J_VERSION}-bin/log4j-slf4j-impl-${LOG4J_VERSION}.jar .
COPY --from=fetcher /tmp/apache-log4j-${LOG4J_VERSION}-bin/log4j-1.2-api-${LOG4J_VERSION}.jar .

# 3. Optional: Update the Prometheus exporter Log4j files if you use it
WORKDIR /opt/solr/contrib/prometheus-exporter/lib
RUN rm -f log4j-api-*.jar log4j-core-*.jar \
    && COPY --from=fetcher /tmp/apache-log4j-${LOG4J_VERSION}-bin/log4j-api-${LOG4J_VERSION}.jar . \
    && COPY --from=fetcher /tmp/apache-log4j-${LOG4J_VERSION}-bin/log4j-core-${LOG4J_VERSION}.jar .

# Fix permissions back to the default solr user
RUN chown -R solr:solr /opt/solr

# Switch back to the standard non-root solr user
USER solr

WORKDIR /opt/solr

COPY nbgallery-docker-entrypoint.sh /opt/solr/docker/scripts
COPY ./config/ /opt/solr/bootstrap

ENTRYPOINT ["nbgallery-docker-entrypoint.sh"]
CMD ["solr-foreground"]

LABEL maintainer="team@nb.gallery" \
      gallery.nb.description="SOLR Container pre-configured with sunspot for NBGallery" \
      gallery.nb.URL="https://github.com/nbgallery/nbgallery-solr"
