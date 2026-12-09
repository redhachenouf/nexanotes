resource "aws_security_group" "tp7_ssh" {
  count       = 0
  description = "Cas de test statique du TP 7"

  ingress {
    description = "Test du controle SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
