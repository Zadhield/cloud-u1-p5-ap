
provider "aws" {
  region = "us-east-1"
}
 
// CREAR SECURITY GROUP EC2
resource "aws_security_group" "mi-sg-ec2" {
  name        = "mi-security-group-terraform-ec2"
  description = "Security Group para mi instancia de Terraform"
  vpc_id      = "vpc-0a48c6136fa5062d1"
}
 
// CREAR SECURITY GROUP ELB ---
resource "aws_security_group" "mi-sg-elb" {
  name        = "mi-security-group-terraform-elb"
  description = "Security Group para mi load balancer de Terraform"
  vpc_id      = "vpc-0a48c6136fa5062d1"
}
 
// REGLAS ENTRADA SG EC2 -------------------------------------------
// Regla de entrada HTTP (solo desde el balanceador)
resource "aws_vpc_security_group_ingress_rule" "http_ingress_ec2" {
  security_group_id            = aws_security_group.mi-sg-ec2.id
  referenced_security_group_id = aws_security_group.mi-sg-elb.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}
 
// Regla SSH (para entrar a las instancias y sacar los logs de cloud-init)
resource "aws_vpc_security_group_ingress_rule" "ssh_ingress_ec2" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "0.0.0.0/0"
}
 
// REGLAS SALIDA SG EC2 -------------------------------------------
// Regla de salida a Internet
resource "aws_vpc_security_group_egress_rule" "internet_egress_ec2" {
  security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}
 
// REGLAS ENTRADA SG ELB -------------------------------------------
// Regla de entrada HTTP
resource "aws_vpc_security_group_ingress_rule" "http_ingress_elb" {
  security_group_id = aws_security_group.mi-sg-elb.id
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
  cidr_ipv4         = "0.0.0.0/0"
}
 
// REGLAS SALIDA SG ELB -------------------------------------------
// Regla de salida a HTTP
resource "aws_vpc_security_group_egress_rule" "http_egress_elb" {
  security_group_id            = aws_security_group.mi-sg-elb.id
  referenced_security_group_id = aws_security_group.mi-sg-ec2.id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}
 
// Creación de las 3 instancias EC2
resource "aws_instance" "mi-instancia-ec2" {
  ami                    = "ami-0f9601fd6d013c5fe"
  instance_type          = "t2.micro"
  key_name               = "mi-primera-llave"
  count                  = 3
  vpc_security_group_ids = [aws_security_group.mi-sg-ec2.id]
  // Aquí el user_data va en texto plano: aws_instance lo codifica solo
  user_data = <<-USERDATA
  #!/bin/bash
 
  # Instalar Apache y Git
  dnf install -y httpd git
 
  # Habilitar e iniciar Apache
  systemctl enable --now httpd
 
  # Descargar la página web desde GitHub y publicarla
  git clone https://github.com/Zadhield/cloud-repaso.git /tmp/web
  cp -r /tmp/web/* /var/www/html/
 
  # Declarar las variables
  IP=$(hostname -I | awk '{print $1}')
  HOSTNAME=$(hostname)
 
  # Reemplazar los marcadores del index.html por los valores reales de la instancia
  sed -i "s/__IP__/$IP/g; s/__HOSTNAME__/$HOSTNAME/g" /var/www/html/index.html
  USERDATA
 
  tags = {
    Name = "mi-instancia-ec2-${count.index + 1}"
  }
 
}
 
// Crear ALB
resource "aws_alb" "mi-alb" {
  name = "mi-alb-terraform"
  // false: Es un balanceador público, true: Es un balanceador privado
  internal           = false
  load_balancer_type = "application"
  ip_address_type    = "ipv4"
  security_groups    = [aws_security_group.mi-sg-elb.id]
  subnets = ["subnet-0db148818a794794e",
    "subnet-04f295724fd94f1b3",
    "subnet-0fac5dcc03b393f83",
    "subnet-055771166eed75b79",
    "subnet-01d81c9edd03a2b15",
  "subnet-029b49b6f73fb0ec0"]
 
  tags = {
    Name = "mi-alb-terraform"
  }
}
 
// Crear el Target Group
resource "aws_lb_target_group" "mi-target-group" {
  name                          = "mi-target-group-terraform"
  port                          = 80 // protocolo con el que se comunica con las instancias
  protocol                      = "HTTP"
  protocol_version              = "HTTP1"
  target_type                   = "instance"
  vpc_id                        = "vpc-0a48c6136fa5062d1" // VPC donde se encuentran las instancias
  load_balancing_algorithm_type = "round_robin"
  // Health Checks
  health_check {
    //Habilitar comprobaciones de salud
    enabled = true
    // Protocolo para el health check
    protocol            = "HTTP"
    port                = 80
    path                = "/"
    interval            = 30    // Tiempo para preguntar
    timeout             = 5     // tiempo máximo de espera
    healthy_threshold   = 2     // Número de respuestas exitosas para considerarlo saludables
    unhealthy_threshold = 2     // Número de respuestas fallidas para considerar la instancia no saludable
    matcher             = "200" // Código de respuesta para declararlo como válido
  }
  tags = {
    Name = "mi-target-group-terraform"
  }
}
 
// Asociar las instancias al target group
resource "aws_lb_target_group_attachment" "mi-target-group-attachment" {
  count = 3
  // Identificador arn del target group
  target_group_arn = aws_lb_target_group.mi-target-group.arn // arn es el nombre con el que se identifica a un recurso de aws
  // Identificador de la instancia EC2 con la que se asociará el target group
  target_id = aws_instance.mi-instancia-ec2[count.index].id
  // Puerto donde están escuchando las instancias, debe ser el mismo que del target group
  port = 80
}
 
// Crear el listener del ALB
// Es donde va a estar escuchando el balanceador
resource "aws_lb_listener" "mi-listener" {
  // Identificador arn del balanceador
  load_balancer_arn = aws_alb.mi-alb.arn
  // Puerto donde está escuchando el listener
  port     = 80
  protocol = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.mi-target-group.arn
  }
}
 
// Mostrar la URL única del balanceador al terminar el apply
output "alb_dns" {
  description = "URL unica para acceder a la pagina"
  value       = "http://${aws_alb.mi-alb.dns_name}"
}