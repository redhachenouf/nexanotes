locals {
  tp7_deploiement_autorise = false
}

resource "aws_security_group" "tp7_ssh" {
  description = "Cas de test statique du TP 7"

  ingress {
    description = "Test du controle SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  lifecycle {
    precondition {
      condition     = local.tp7_deploiement_autorise
      error_message = "TP 7 : ce groupe de securite est reserve a l'analyse statique."
    }
  }
}
