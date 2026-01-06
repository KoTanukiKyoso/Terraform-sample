############################
# 共通タグ
############################
locals {
  name_prefix = var.project

  common_tags = {
    Project = var.project
    Managed = "terraform"
  }
}

############################
# VPC
############################
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-vpc"
  })
}

# 重要: Fargate/ALBなどはDNSを多用するので
# enable_dns_support/hostnames をtrueにするのが基本です。

############################
# Internet Gateway（Public Subnetがインターネットへ出るための出口）
############################
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-igw"
  })
}

############################
# Subnets（Public x2, Private x2）
############################

# Public Subnet：ALBやNAT Gatewayを置く場所
resource "aws_subnet" "public" {
  count             = length(var.azs)
  vpc_id            = aws_vpc.this.id
  availability_zone = var.azs[count.index]
  cidr_block        = var.public_subnet_cidrs[count.index]

  # Public Subnetでインスタンス起動時にPublic IP自動付与する設定
  # ただしECS(Fargate)は通常 public IP を付けないので、ここは主に踏み台/検証用EC2向け。
  map_public_ip_on_launch = true

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-public-${replace(var.azs[count.index], "ap-northeast-1", "")}"
    Tier = "public"
  })
}

# Private Subnet：ECSタスクやRDSを置く場所（外部から直接入れない）
resource "aws_subnet" "private" {
  count             = length(var.azs)
  vpc_id            = aws_vpc.this.id
  availability_zone = var.azs[count.index]
  cidr_block        = var.private_subnet_cidrs[count.index]

  map_public_ip_on_launch = false

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-private-${replace(var.azs[count.index], "ap-northeast-1", "")}"
    Tier = "private"
  })
}

############################
# Route Tables
############################

# Public Route Table：0.0.0.0/0 を IGW へ
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-public-rt"
  })
}

resource "aws_route" "public_internet" {
  route_table_id         = aws_route_table.public.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

# Public Subnet を Public Route Table に関連付け
resource "aws_route_table_association" "public" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

############################
# NAT Gateway（Private Subnet から外部へ出るための出口）
############################

# NATはPublic Subnet上に置き、EIPが必要
resource "aws_eip" "nat" {
  count  = var.enable_nat_gateway ? 1 : 0
  domain = "vpc"

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-nat-eip"
  })
}

# 学習用途は NATを1つにしてコストを抑える（single NAT）
# ※ 本番はAZごとにNATを置く構成も検討（可用性とコストのトレードオフ）
resource "aws_nat_gateway" "this" {
  count         = var.enable_nat_gateway ? 1 : 0
  allocation_id = aws_eip.nat[0].id
  subnet_id     = aws_subnet.public[0].id

  depends_on = [aws_internet_gateway.this]

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-nat"
  })
}

# Private Route Table：0.0.0.0/0 を NAT へ（enable_nat_gateway=falseの場合は作らない）
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id

  tags = merge(local.common_tags, {
    Name = "${local.name_prefix}-private-rt"
  })
}

resource "aws_route" "private_internet_via_nat" {
  count                  = var.enable_nat_gateway ? 1 : 0
  route_table_id         = aws_route_table.private.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.this[0].id
}

# Private Subnet を Private Route Table に関連付け
resource "aws_route_table_association" "private" {
  count          = length(aws_subnet.private)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}
