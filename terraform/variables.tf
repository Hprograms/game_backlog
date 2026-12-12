# ==========================================
# 外部から渡す変数定義
# デフォルト値を持たせることで、tfvars なしでも安全に plan / apply できる
# ==========================================

variable "domain_name" {
  description = "ツミクエストの公開ルートドメイン名"
  type        = string
  default     = "tsumiquest.com"
}
