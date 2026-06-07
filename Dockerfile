FROM percona/percona-xtradb-cluster:8.4

USER root

RUN microdnf install -y --nodocs percona-xtradb-cluster-garbd \
    && microdnf clean all \
    && rm -rf /var/cache/yum /var/cache/dnf

COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod 0755 /usr/local/bin/docker-entrypoint.sh

LABEL org.opencontainers.image.title="galera-arbitrator" \
      org.opencontainers.image.description="Percona XtraDB Cluster 8.4 compatible Galera arbitrator using garbd" \
      org.opencontainers.image.source="https://github.com/LukasMojzis/galera-arbitrator"

USER 1001

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
CMD []
