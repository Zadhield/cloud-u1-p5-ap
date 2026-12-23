provider "aws" {
 region = "us-east-1"
}
# ==========================================
# SECURITY GROUP
# ==========================================
resource "aws_security_group" "mi-sg-rds" {
 name        = "mi-security-group-rds"
 description = "Security Group PostgreSQL"
 vpc_id      = "vpc-0a48c6136fa5062d1"
 tags = {
   Name = "SG-RDS"
 }
}
# Permitir conexiones PostgreSQL desde la VPC
resource "aws_vpc_security_group_ingress_rule" "postgresql" {
 security_group_id = aws_security_group.mi-sg-rds.id
 cidr_ipv4   = "172.31.0.0/16"
 from_port   = 5432
 to_port     = 5432
 ip_protocol = "tcp"
}
# ==========================================
# DB SUBNET GROUP
# ==========================================
resource "aws_db_subnet_group" "mi-subnet-group" {
 name = "mi-subnet-group-rds"
 subnet_ids = [
   "subnet-0db148818a794794e",
    "subnet-04f295724fd94f1b3",
    "subnet-0fac5dcc03b393f83",
    "subnet-055771166eed75b79",
    "subnet-01d81c9edd03a2b15",
  "subnet-029b49b6f73fb0ec0"
 ]
 tags = {
   Name = "Mi-Subnet-Group-RDS"
 }
}
# ==========================================
# RDS MULTI-AZ CLUSTER
# ==========================================
resource "aws_rds_cluster" "mi-cluster" {
 cluster_identifier = "mi-cluster-postgresql"
 engine         = "postgres"
 engine_version = "16"
 db_cluster_instance_class = "db.c6gd.medium"
 # Almacenamiento
 allocated_storage = 100
 storage_type      = "io1"
 iops              = 1000
 # Base de datos
 database_name   = "midatabase"
 master_username = "postgres"
 master_password = "MiClave123456"
 port = 5432
 # Zonas de disponibilidad
 availability_zones = [
   "us-east-1b",
   "us-east-1d",
   "us-east-1f"
 ]
 # Configuracion de red
 db_subnet_group_name = aws_db_subnet_group.mi-subnet-group.name
 vpc_security_group_ids = [
    aws_security_group.mi-sg-rds.id
 ]
 publicly_accessible = false
 # Backups y seguridad
 backup_retention_period = 1
 storage_encrypted       = true
 # Facilitar la eliminacion en el taller
 skip_final_snapshot = true
 deletion_protection = false
 tags = {
   Name = "Mi-Cluster-PostgreSQL"
   }

}
resource "aws_db_cluster_snapshot" "mi-backup" {
    db_cluster_identifier = aws_rds_cluster.mi-cluster.id 
    db_cluster_snapshot_identifier= "mi-snapshot-22122027"
    }