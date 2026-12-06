# Terraform + Docker: Persistent Visit Counter

![Terraform Docker Lifecycle](https://github.com/DemetarKalev-1/terraform-docker-redis/actions/workflows/terraform-docker.yml/badge.svg)

**Option 2: Persistent Application Database** (Flask + Redis).

Terraform (kreuzwerker/docker provider) builds and deploys two containers on one user-defined network:

| Resource | Role |
|---|---|
| `flask-app` | Flask app. `/` increments a visit counter in Redis, `/health` pings Redis. Published on `127.0.0.1:8080` only. |
| `redis` | Redis with append-only persistence. Not published to the host. Reached by the hostname `redis`. |
| `tfdemo-net` | Custom bridge network shared by both containers. |
| `tfdemo-redis-data` | Named volume mounted at `/data` in the Redis container. |

**Industry use:** stateful services must survive container replacement. The named volume plus append-only persistence means the counter is kept when the Redis container is destroyed and recreated by Terraform, which is the same pattern used for databases and queues behind rolling updates and recovery.

## Deploy, test and destroy

Needs Docker, Terraform 1.5+, curl and jq.

```bash
cd terraform
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
cd ..

docker ps
docker network inspect tfdemo-net

bash scripts/test_connectivity.sh      # Flask -> Redis by name, counter stored in Redis
bash scripts/persistence_demo.sh       # remove Redis, terraform apply, counter preserved

cd terraform
terraform plan                         # expected: No changes
terraform destroy
```

## Pipeline

`.github/workflows/terraform-docker.yml` runs the same sequence on a GitHub-hosted runner on every push, including the second `terraform plan` and `terraform destroy`. Open the latest run under the Actions tab for the output.
