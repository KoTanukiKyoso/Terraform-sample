variable "aws_region" {
  type        = string
  description = "AWSリージョン"
  default     = "ap-northeast-1"
}

variable "aws_profile" {
  type        = string
  description = "AWS CLI のプロファイル名（SSO利用）"
  default     = "kajihara-pc30"
}

variable "project" {
  type        = string
  description = "リソース名の接頭辞"
  default     = "learn"
}

variable "vpc_cidr" {
  type        = string
  description = "VPCのCIDR"
  default     = "10.0.0.0/16"
}

variable "azs" {
  type        = list(string)
  description = "利用するAZのリスト"
  default     = ["ap-northeast-1a", "ap-northeast-1c"]
}

variable "public_subnet_cidrs" {
  type        = list(string)
  description = "Public SubnetのCIDR（azsと同じ順番で2つ）"
  default     = ["10.0.1.0/24", "10.0.3.0/24"]
}

variable "private_subnet_cidrs" {
  type        = list(string)
  description = "Private SubnetのCIDR（azsと同じ順番で2つ）"
  default     = ["10.0.11.0/24", "10.0.13.0/24"]
}

variable "enable_nat_gateway" {
  type        = bool
  description = "NAT Gatewayを作るか（学習で一旦falseにすると節約にもなる）"
  default     = true
}
