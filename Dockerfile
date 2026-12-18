# The package, the pinned IPM release file and the volume's root. The package installs at the first start, not at build.
FROM containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3

USER root
# The volume's root must belong to the instance's user (uid 51773); a new named volume takes its ownership from this folder.
RUN mkdir -p /durable && chown 51773:51773 /durable

USER irisowner
COPY --chown=irisowner:irisowner module.xml /opt/ocudocket/pkg/module.xml
COPY --chown=irisowner:irisowner src/ /opt/ocudocket/pkg/src/
COPY --chown=irisowner:irisowner data/ /opt/ocudocket/pkg/data/
COPY --chown=irisowner:irisowner expected/ /opt/ocudocket/pkg/expected/
COPY --chown=irisowner:irisowner release/ /opt/ocudocket/pkg/release/
COPY --chown=irisowner:irisowner python/ /opt/ocudocket/pkg/python/
COPY --chown=irisowner:irisowner web/dist/ /opt/ocudocket/pkg/web/dist/
COPY --chown=irisowner:irisowner docker/ /opt/ocudocket/docker/
ENV ISC_DATA_DIRECTORY=/durable/iris
CMD ["--before","/opt/ocudocket/docker/before-start.sh","--after","/opt/ocudocket/docker/after-start.sh"]
