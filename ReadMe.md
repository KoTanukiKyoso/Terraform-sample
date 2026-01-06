ログイン：
aws sso login --profile kajihara-pc30

ログイン情報：
aws sts get-caller-identity --profile kajihara-pc30

ECRログイン：
aws ecr get-login-password --region ap-northeast-1 --profile kajihara-pc30 | docker login --username AWS --password-stdin 1234567.dkr.ecr.ap-northeast-1.amazonaws.com

docker compose down
docker build -t ecs-demo:v3 .
docker build --provenance=false -t ecs-demo . 

// docker compose up -d
docker tag ecs-demo:latest 1234567.dkr.ecr.ap-northeast-1.amazonaws.com/ecs-demo:v3
docker push 1234567.dkr.ecr.ap-northeast-1.amazonaws.com/ecs-demo:v1

aws sso login --profile kajihara-pc30
terraform plan -out=tfplan
terraform apply tfplan