# OcuDocket's Superset: the pinned Apache Superset image with the IRIS dialect, OcuDocket's engine spec, its settings, its
# start script and the report's bundle. The two installs below are the only ones, and they install no dependencies.
FROM apache/superset:6.1.0@sha256:16b50bbef6648912a79e3293d418fefa743ce555d36c5af6b85d859119ed7f88
USER root
COPY ocudocket_superset /tmp/ocudocket_superset
RUN uv pip install --python /app/.venv/bin/python --no-cache --no-deps sqlalchemy-iris==0.18.1
RUN uv pip install --python /app/.venv/bin/python --no-cache --no-deps --no-build-isolation /tmp/ocudocket_superset
COPY superset_config.py /app/pythonpath/superset_config.py
COPY start.sh database.py sco-data.uuid /app/ocudocket/
COPY report /app/ocudocket/report
RUN chmod 755 /app/ocudocket/start.sh
USER superset
ENTRYPOINT ["/app/ocudocket/start.sh"]
