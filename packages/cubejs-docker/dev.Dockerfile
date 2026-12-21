FROM tmdcio/node:24.24.0-noble-fips-rfcurated AS builder

ARG IMAGE_VERSION=dev

ENV CUBEJS_DOCKER_IMAGE_VERSION=$IMAGE_VERSION \
    CUBEJS_DOCKER_IMAGE_TAG=dev \
    CI=0

USER root

RUN mkdir -p /var/lib/apt/lists/partial && \
    chmod -R 755 /var/lib/apt

# JDK here for node-java compile (Databricks JDBC); final stage uses JRE only.
# CVE-2026-114938: Ubuntu noble lacks 17.0.21.1 — Temurin tarball until apt catches up.
# TODO(ajinkya): When noble-security ships openjdk-17 >= 17.0.21.1, undo Temurin:
#   remove this tarball install + JAVA_HOME, restore `apt install openjdk-17-jdk-headless`
#   (and matching --only-upgrade), delete /usr/lib/jvm/temurin-17.
ENV JAVA_HOME=/usr/lib/jvm/temurin-17
ENV PATH="${JAVA_HOME}/bin:${PATH}"
RUN DEBIAN_FRONTEND=noninteractive \
    && apt-get update \
    && apt-get install -y --no-install-recommends --only-upgrade apt libapt-pkg6.0t64 \
    && apt-get install -y --no-install-recommends libssl3 curl ca-certificates \
       cmake python3 python3.12 libpython3.12-dev gcc g++ make \
    && apt-get upgrade -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold \
    && apt-get remove -y --purge 'openjdk-17-*' 2>/dev/null || true \
    && curl -fsSL \
         "https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jdk_x64_linux_hotspot_17.0.21.1_2.tar.gz" \
         -o /tmp/temurin17.tar.gz \
    && mkdir -p "${JAVA_HOME}" \
    && tar -xzf /tmp/temurin17.tar.gz -C "${JAVA_HOME}" --strip-components=1 \
    && rm -f /tmp/temurin17.tar.gz \
    && java -version 2>&1 | grep -F '17.0.21.1' \
    && rm -rf /var/lib/apt/lists/*

ENV RUSTUP_HOME=/usr/local/rustup \
    CARGO_HOME=/usr/local/cargo \
    PATH=/usr/local/cargo/bin:$PATH

# [DataOS] Pin 1.90.0 — upstream uses an older nightly
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | \
    sh -s -- --profile minimal --default-toolchain 1.90.0 -y

ENV CUBESTORE_SKIP_POST_INSTALL=true \
    NODE_ENV=development

WORKDIR /cubejs

COPY package.json .
COPY lerna.json .
COPY yarn.lock .
COPY tsconfig.base.json .
COPY rollup.config.js .
COPY packages/cubejs-linter packages/cubejs-linter

COPY rust/cubesql/package.json rust/cubesql/package.json
COPY rust/cubestore/package.json rust/cubestore/package.json
COPY rust/cubestore/bin rust/cubestore/bin

COPY packages/cubejs-backend-shared/package.json packages/cubejs-backend-shared/package.json
COPY packages/cubejs-base-driver/package.json packages/cubejs-base-driver/package.json
COPY packages/cubejs-backend-native/package.json packages/cubejs-backend-native/package.json
COPY packages/cubejs-backend-cloud/package.json packages/cubejs-backend-cloud/package.json
COPY packages/cubejs-api-gateway/package.json packages/cubejs-api-gateway/package.json
COPY packages/cubejs-cli/package.json packages/cubejs-cli/package.json
COPY packages/cubejs-query-orchestrator/package.json packages/cubejs-query-orchestrator/package.json
COPY packages/cubejs-schema-compiler/package.json packages/cubejs-schema-compiler/package.json
COPY packages/cubejs-server/package.json packages/cubejs-server/package.json
COPY packages/cubejs-server-core/package.json packages/cubejs-server-core/package.json
COPY packages/cubejs-dbt-schema-extension/package.json packages/cubejs-dbt-schema-extension/package.json
COPY packages/cubejs-jdbc-driver/package.json packages/cubejs-jdbc-driver/package.json

COPY packages/cubejs-athena-driver/package.json packages/cubejs-athena-driver/package.json
COPY packages/cubejs-bigquery-driver/package.json packages/cubejs-bigquery-driver/package.json
COPY packages/cubejs-clickhouse-driver/package.json packages/cubejs-clickhouse-driver/package.json
COPY packages/cubejs-crate-driver/package.json packages/cubejs-crate-driver/package.json
COPY packages/cubejs-dremio-driver/package.json packages/cubejs-dremio-driver/package.json
COPY packages/cubejs-druid-driver/package.json packages/cubejs-druid-driver/package.json
COPY packages/cubejs-duckdb-driver/package.json packages/cubejs-duckdb-driver/package.json
COPY packages/cubejs-elasticsearch-driver/package.json packages/cubejs-elasticsearch-driver/package.json
COPY packages/cubejs-firebolt-driver/package.json packages/cubejs-firebolt-driver/package.json
COPY packages/cubejs-hive-driver/package.json packages/cubejs-hive-driver/package.json
COPY packages/cubejs-mongobi-driver/package.json packages/cubejs-mongobi-driver/package.json
COPY packages/cubejs-mssql-driver/package.json packages/cubejs-mssql-driver/package.json
COPY packages/cubejs-mysql-driver/package.json packages/cubejs-mysql-driver/package.json
COPY packages/cubejs-cubestore-driver/package.json packages/cubejs-cubestore-driver/package.json
COPY packages/cubejs-oracle-driver/package.json packages/cubejs-oracle-driver/package.json
COPY packages/cubejs-redshift-driver/package.json packages/cubejs-redshift-driver/package.json
COPY packages/cubejs-postgres-driver/package.json packages/cubejs-postgres-driver/package.json
COPY packages/cubejs-questdb-driver/package.json packages/cubejs-questdb-driver/package.json
COPY packages/cubejs-materialize-driver/package.json packages/cubejs-materialize-driver/package.json
COPY packages/cubejs-prestodb-driver/package.json packages/cubejs-prestodb-driver/package.json
COPY packages/cubejs-trino-driver/package.json packages/cubejs-trino-driver/package.json
COPY packages/cubejs-pinot-driver/package.json packages/cubejs-pinot-driver/package.json
COPY packages/cubejs-snowflake-driver/package.json packages/cubejs-snowflake-driver/package.json
COPY packages/cubejs-sqlite-driver/package.json packages/cubejs-sqlite-driver/package.json
COPY packages/cubejs-ksql-driver/package.json packages/cubejs-ksql-driver/package.json
COPY packages/cubejs-vertica-driver/package.json packages/cubejs-vertica-driver/package.json
COPY packages/cubejs-spark-driver/package.json packages/cubejs-spark-driver/package.json
COPY packages/cubejs-fabric-driver/package.json packages/cubejs-fabric-driver/package.json

# templates: server-core runtime dep; clients: required by root rollup.config.js
COPY packages/cubejs-templates/package.json packages/cubejs-templates/package.json
COPY packages/cubejs-client-core/package.json packages/cubejs-client-core/package.json
COPY packages/cubejs-client-react/package.json packages/cubejs-client-react/package.json
COPY packages/cubejs-client-vue3/package.json packages/cubejs-client-vue3/package.json
COPY packages/cubejs-client-ws-transport/package.json packages/cubejs-client-ws-transport/package.json
# Omitted: testing-shared, testing, playground, client-ngx (ng OOM in CI)

RUN yarn policies set-version v1.22.22
# https://github.com/yarnpkg/yarn/issues/4890
RUN yarn config set network-timeout 120000 -g

# Not --frozen-lockfile: image COPYs a subset of workspaces vs full monorepo yarn.lock
RUN yarn install

FROM builder AS prod_base_dependencies

COPY packages/cubejs-databricks-jdbc-driver/package.json packages/cubejs-databricks-jdbc-driver/package.json
RUN mkdir packages/cubejs-databricks-jdbc-driver/bin
# Skip Databricks JAR download during yarn install
RUN echo '#!/usr/bin/env node' > packages/cubejs-databricks-jdbc-driver/bin/post-install

# Fresh prod tree so Lerna/Nx (dev tooling) do not ship in the final image
RUN rm -rf node_modules && yarn install --production

FROM prod_base_dependencies AS prod_dependencies

COPY packages/cubejs-databricks-jdbc-driver/bin packages/cubejs-databricks-jdbc-driver/bin
RUN yarn install --prod --ignore-scripts

# Clean prod install often omits java/build; Databricks JDBC needs jvm_dll_path.json (needs JDK)
RUN cd node_modules/java && npm run install && \
    test -f build/jvm_dll_path.json

# CVE-2026-14257 (brace-expansion@1.x via minimatch) + java test jars
RUN rm -rf node_modules/lerna node_modules/nx \
    node_modules/minimatch/node_modules/brace-expansion \
    node_modules/minimatch \
    node_modules/java/test

RUN HSQLDB_JAR="/cubejs/node_modules/@cubejs-backend/jdbc/drivers-10.17/hsqldb.jar" && \
    if [ -f "$HSQLDB_JAR" ]; then \
      curl -fsSL -o "$HSQLDB_JAR" \
        "https://repo1.maven.org/maven2/org/hsqldb/hsqldb/2.7.4/hsqldb-2.7.4.jar"; \
    fi

FROM builder AS build

RUN yarn install

# [DataOS] Full rust/cube tree (upstream often copies only cubestore + cubesql)
COPY rust/cubestore/ rust/cubestore/
COPY rust/cubesql/ rust/cubesql/
COPY rust/cube/ rust/cube/

COPY packages/cubejs-backend-shared/ packages/cubejs-backend-shared/
COPY packages/cubejs-base-driver/ packages/cubejs-base-driver/
COPY packages/cubejs-backend-native/ packages/cubejs-backend-native/
COPY packages/cubejs-backend-cloud/ packages/cubejs-backend-cloud/
COPY packages/cubejs-api-gateway/ packages/cubejs-api-gateway/
COPY packages/cubejs-cli/ packages/cubejs-cli/
COPY packages/cubejs-query-orchestrator/ packages/cubejs-query-orchestrator/
COPY packages/cubejs-schema-compiler/ packages/cubejs-schema-compiler/
COPY packages/cubejs-server/ packages/cubejs-server/
COPY packages/cubejs-server-core/ packages/cubejs-server-core/
COPY packages/cubejs-dbt-schema-extension/ packages/cubejs-dbt-schema-extension/
COPY packages/cubejs-jdbc-driver/ packages/cubejs-jdbc-driver/
COPY packages/cubejs-databricks-jdbc-driver/ packages/cubejs-databricks-jdbc-driver/

COPY packages/cubejs-athena-driver/ packages/cubejs-athena-driver/
COPY packages/cubejs-bigquery-driver/ packages/cubejs-bigquery-driver/
COPY packages/cubejs-clickhouse-driver/ packages/cubejs-clickhouse-driver/
COPY packages/cubejs-crate-driver/ packages/cubejs-crate-driver/
COPY packages/cubejs-dremio-driver/ packages/cubejs-dremio-driver/
COPY packages/cubejs-druid-driver/ packages/cubejs-druid-driver/
COPY packages/cubejs-duckdb-driver/ packages/cubejs-duckdb-driver/
COPY packages/cubejs-elasticsearch-driver/ packages/cubejs-elasticsearch-driver/
COPY packages/cubejs-firebolt-driver/ packages/cubejs-firebolt-driver/
COPY packages/cubejs-hive-driver/ packages/cubejs-hive-driver/
COPY packages/cubejs-mongobi-driver/ packages/cubejs-mongobi-driver/
COPY packages/cubejs-mssql-driver/ packages/cubejs-mssql-driver/
COPY packages/cubejs-mysql-driver/ packages/cubejs-mysql-driver/
COPY packages/cubejs-cubestore-driver/ packages/cubejs-cubestore-driver/
COPY packages/cubejs-oracle-driver/ packages/cubejs-oracle-driver/
COPY packages/cubejs-redshift-driver/ packages/cubejs-redshift-driver/
COPY packages/cubejs-postgres-driver/ packages/cubejs-postgres-driver/
COPY packages/cubejs-questdb-driver/ packages/cubejs-questdb-driver/
COPY packages/cubejs-materialize-driver/ packages/cubejs-materialize-driver/
COPY packages/cubejs-prestodb-driver/ packages/cubejs-prestodb-driver/
COPY packages/cubejs-trino-driver/ packages/cubejs-trino-driver/
COPY packages/cubejs-pinot-driver/ packages/cubejs-pinot-driver/
COPY packages/cubejs-snowflake-driver/ packages/cubejs-snowflake-driver/
COPY packages/cubejs-sqlite-driver/ packages/cubejs-sqlite-driver/
COPY packages/cubejs-ksql-driver/ packages/cubejs-ksql-driver/
COPY packages/cubejs-vertica-driver/ packages/cubejs-vertica-driver/
COPY packages/cubejs-spark-driver/ packages/cubejs-spark-driver/
COPY packages/cubejs-fabric-driver/ packages/cubejs-fabric-driver/

COPY packages/cubejs-templates/ packages/cubejs-templates/
COPY packages/cubejs-client-core/ packages/cubejs-client-core/
COPY packages/cubejs-client-react/ packages/cubejs-client-react/
COPY packages/cubejs-client-vue3/ packages/cubejs-client-vue3/
COPY packages/cubejs-client-ws-transport/ packages/cubejs-client-ws-transport/

# GHSA-3jch-9qgp-4844
RUN cd /cubejs/rust/cube/cubeshared && cargo update flatbuffers && \
    cd /cubejs/rust/cube/cubestore-ws-transport && cargo update flatbuffers && \
    cd /cubejs/rust/cubesql && cargo update flatbuffers@2.1.2 && \
    cd /cubejs/packages/cubejs-backend-native && cargo update flatbuffers@2.1.2 && \
    cd /cubejs/rust/cube && cargo update -p quinn-proto && \
    cargo update -p self_cell --precise 1.2.0

RUN yarn build

# Packages not copied into this image
RUN yarn lerna run build \
    --ignore @cubejs-client/ngx \
    --ignore @cubejs-client/playground \
    --ignore @cubejs-backend/testing-shared

# [DataOS] Compile native module from source (no upstream prebuilt binary)
RUN cd packages/cubejs-backend-native && npm run native:build-release-python

# Final image takes node_modules from prod_dependencies
RUN find . -name 'node_modules' -type d -prune -exec rm -rf '{}' +

FROM build AS scrub

RUN rm -rf packages/cubejs-server/examples && \
    find packages/cubejs-server -type d -name examples -prune -exec rm -rf {} + 2>/dev/null || true && \
    for lock in packages/cubejs-backend-native/Cargo.lock rust/cubesql/Cargo.lock; do \
      if [ -f "$lock" ] && grep -q 'name = "flatbuffers"' "$lock" && grep -q 'version = "2.1.2"' "$lock"; then \
        rm -f "$lock"; \
      fi; \
    done

FROM tmdcio/node:24.24.0-noble-fips-rfcurated AS final

ARG IMAGE_VERSION=dev

ENV DEBIAN_FRONTEND=noninteractive \
    CUBEJS_DOCKER_IMAGE_VERSION=$IMAGE_VERSION \
    CUBEJS_DOCKER_IMAGE_TAG=dev

USER root

RUN mkdir -p /var/lib/apt/lists/partial && \
    chmod -R 755 /var/lib/apt

# JRE for Databricks JDBC at runtime.
# CVE-2026-114938: Temurin 17.0.21.1 (Ubuntu noble apt still lacks the .1 fix).
# TODO(ajinkya): When noble-security ships openjdk-17-jre-headless >= 17.0.21.1, undo Temurin:
#   remove tarball install + JAVA_HOME, restore apt openjdk-17-jre-headless, delete temurin-17 tree,
#   and drop the curl install if it is only needed for this download.
ENV JAVA_HOME=/usr/lib/jvm/temurin-17
ENV PATH="${JAVA_HOME}/bin:${PATH}"
RUN apt-get update \
    && apt-get install -y --no-install-recommends --only-upgrade apt libapt-pkg6.0t64 \
    && apt-get install -y --no-install-recommends ca-certificates curl python3.12 libpython3.12 \
    && apt-get upgrade -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold \
    && apt-get remove -y --purge 'openjdk-17-*' 2>/dev/null || true \
    && curl -fsSL \
         "https://github.com/adoptium/temurin17-binaries/releases/download/jdk-17.0.21.1%2B2/OpenJDK17U-jre_x64_linux_hotspot_17.0.21.1_2.tar.gz" \
         -o /tmp/temurin17.tar.gz \
    && mkdir -p "${JAVA_HOME}" \
    && tar -xzf /tmp/temurin17.tar.gz -C "${JAVA_HOME}" --strip-components=1 \
    && rm -f /tmp/temurin17.tar.gz \
    && java -version 2>&1 | grep -F '17.0.21.1' \
    && apt-get purge -y --auto-remove curl \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /cubejs

COPY --from=scrub /cubejs .
COPY --from=prod_dependencies /cubejs .

# GHSA-cfx6-94gc-h774: @cubejs-infra/post-installer@0.0.7 vendors
# @cubejs-backend/shared 0.33.20. Native is compiled from source in the
# builder, so the runtime image does not need the downloader.
RUN test -f /cubejs/packages/cubejs-backend-native/index.node && \
    rm -rf /cubejs/node_modules/@cubejs-infra/post-installer \
           /cubejs/packages/cubejs-backend-native/node_modules/@cubejs-infra/post-installer

COPY packages/cubejs-docker/bin/cubejs-dev /usr/local/bin/cubejs

# Required so require() resolves from /cube/conf
ENV NODE_PATH=/cube/conf/node_modules:/cubejs/node_modules \
    PYTHONUNBUFFERED=1 \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

RUN ln -s /cubejs/packages/cubejs-docker /cube && \
    ln -s /cubejs/rust/cubestore/bin/cubestore-dev /usr/local/bin/cubestore-dev

# tar CVEs: npm (with its bundled tar, ip-address, undici, minimatch) and the tar
# used only by node-gyp / node-pre-gyp / sqlite3 install scripts are build-time
# tools. `cubejs server` with CUBEJS_DEV_MODE=false never calls them. The require
# check fails the build if a runtime module starts needing what was removed.
RUN rm -rf /usr/local/lib/node_modules/npm /usr/local/bin/npm /usr/local/bin/npx && \
    find /cubejs -type d -path '*/node_modules/tar' -prune -exec rm -rf {} + && \
    cd /cubejs && \
    node -e "for (const m of ['sqlite3', 'duckdb', '@cubejs-backend/native', '@cubejs-backend/server', '@cubejs-backend/mssql-driver', '@cubejs-backend/postgres-driver', '@cubejs-backend/snowflake-driver']) require(m)"

WORKDIR /cube/conf

EXPOSE 4000

CMD ["cubejs", "server"]
