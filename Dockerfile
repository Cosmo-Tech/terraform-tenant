ARG IMAGE=registry.cosmotech.com/proxy-chainguard/cosmotech/terraform-bash

FROM ${IMAGE}

WORKDIR /app
COPY --chown=65532:65532 . /app/
COPY --chown=65532:65532 --chmod=0755 _run-terraform.sh /app/_run-terraform.sh

ENTRYPOINT []
CMD ["_run-terraform.sh"]
