#!/bin/bash

set -euxo pipefail

## 251201-GEA: we use Ophelia as job scheduler
# service cron start
configure-trusted-proxies.sh
initialize-wiki.sh

apache2-foreground
