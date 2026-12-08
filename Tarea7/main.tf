provider "aws" {
  region = "us-east-1"
}

// CREAR SECURITY GROUP EC2
resource "aws_security_group" "mi-sg-ap2" {
  name        = "mi-security-group-terraform-ap2"
  description = "Security Group para mi instancia de Terraform"
  vpc_id      = "vpc-0a48c6136fa5062d1"
}

// CREAR SECURITY GROUP ELB
resource "aws_security_group" "mi-sg-terraform-elb" {
  name        = "mi-security-group-terraform-elb"
  description = "Security Group para mi load balancer de Terraform"
  vpc_id      = "vpc-0a48c6136fa5062d1"
}

// REGLAS DE ENTRADA INSTANCIAS
resource "aws_vpc_security_group_ingress_rule" "entrada_ssh_instancias" {
  security_group_id = aws_security_group.mi-sg-ap2.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_vpc_security_group_ingress_rule" "entrada_http_instancias" {
  security_group_id = aws_security_group.mi-sg-ap2.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  referenced_security_group_id = aws_security_group.mi-sg-terraform-elb.id
}

// REGLAS DE SALIDA INSTANCIAS
resource "aws_vpc_security_group_egress_rule" "salida_all_traffic_instancias" {
  security_group_id = aws_security_group.mi-sg-ap2.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

// REGLAS DE ENTRADA ELB
resource "aws_vpc_security_group_ingress_rule" "entrada_elb" {
  security_group_id = aws_security_group.mi-sg-terraform-elb.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}

// REGLAS DE SALIDA ELB
resource "aws_vpc_security_group_egress_rule" "salida_all_traffic_elb" {
  security_group_id = aws_security_group.mi-sg-terraform-elb.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

// INSTANCIAS EC2
resource "aws_instance" "mi_instancia_web" {
  ami             = "ami-03131b864b200af53"                                 
  instance_type   = "t2.medium"                            
  key_name        = "mi-primera-llave"                             
  count           = 3      
  tags = {
    Name = "Instancia ELB - ${count.index + 1}" 
  }

  vpc_security_group_ids = [aws_security_group.mi-sg-ap2.id]
}