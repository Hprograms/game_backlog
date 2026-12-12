# ==========================================
# キャッシュサーバー（Amazon ElastiCache for Redis）
# IGDB API のゲーム検索結果をキャッシュし、レート制限回避と検索高速化を実現する
# ==========================================

# Redis を配置するプライベートサブネットグループ（2AZ）
resource "aws_elasticache_subnet_group" "main" {
  name       = "${local.project_name}-redis-subnet-group"
  subnet_ids = [aws_subnet.private_1a.id, aws_subnet.private_1c.id]
}

# Redis クラスター（プライベートサブネット内で ECS からのみアクセス可能）
resource "aws_elasticache_cluster" "main" {
  cluster_id           = "${local.project_name}-redis"
  engine               = "redis"
  node_type            = "cache.t3.micro"
  num_cache_nodes      = 1
  parameter_group_name = "default.redis7"
  subnet_group_name    = aws_elasticache_subnet_group.main.name
  security_group_ids   = [aws_security_group.redis.id]
}
