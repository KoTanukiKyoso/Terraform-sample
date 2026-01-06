resource "aws_ecr_repository" "this" {
  name = "${var.project}-ecs-demo"
  tags = local.common_tags
}
