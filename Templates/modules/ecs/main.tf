# ECS Module - Cluster, Task Definitions, Services

data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

resource "aws_ecs_cluster" "main" {
  name = "${var.project_name}-cluster"

  setting {
    name  = "containerInsights"
    value = "disabled"
  }

  tags = {
    cicd        = var.project_name
    Environment = var.environment
  }
}

resource "aws_ecs_cluster_capacity_providers" "main" {
  cluster_name = aws_ecs_cluster.main.name

  capacity_providers = ["FARGATE", "FARGATE_SPOT"]

  default_capacity_provider_strategy {
    capacity_provider = "FARGATE"
    weight            = 1
  }
}

resource "aws_cloudwatch_log_group" "ecs" {
  name              = "/ecs/${var.project_name}"
  retention_in_days = 30

  tags = {
    cicd        = var.project_name
    Environment = var.environment
  }
}

resource "aws_ecs_task_definition" "main" {
  family                   = "${var.project_name}-task"
  cpu                      = "256"
  memory                   = "512"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  execution_role_arn       = var.task_execution_role_arn
  task_role_arn            = var.task_role_arn

  container_definitions = jsonencode([
    {
      name      = "${var.project_name}-container"
      image     = "${data.aws_caller_identity.current.account_id}.dkr.ecr.${data.aws_region.current.name}.amazonaws.com/${var.project_name}-repository:latest"
      essential = true
      portMappings = [
        {
          containerPort = 80
          hostPort      = 80
          protocol      = "tcp"
        }
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.ecs.name
          "awslogs-region"        = data.aws_region.current.name
          "awslogs-stream-prefix" = var.project_name
        }
      }
    }
  ])

  tags = {
    cicd        = var.project_name
    Environment = var.environment
  }
}

resource "aws_ecs_service" "production" {
  name            = "${var.project_name}-production"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.main.arn
  desired_count   = 0
  launch_type     = "FARGATE"

  enable_execute_command = true

  network_configuration {
    assign_public_ip = true
    security_groups  = [var.ecs_security_group_id]
    subnets          = [var.public_subnet_1_id, var.public_subnet_2_id]
  }

  load_balancer {
    target_group_arn = var.production_target_group_arn
    container_name   = "${var.project_name}-container"
    container_port   = 80
  }

  deployment_maximum_percent         = 200
  deployment_minimum_healthy_percent = 100

  tags = {
    cicd        = var.project_name
    Environment = var.environment
  }
}

resource "aws_ecs_service" "canary" {
  name            = "${var.project_name}-canary"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.main.arn
  desired_count   = 0
  launch_type     = "FARGATE"

  enable_execute_command = true

  network_configuration {
    assign_public_ip = true
    security_groups  = [var.ecs_security_group_id]
    subnets          = [var.public_subnet_1_id, var.public_subnet_2_id]
  }

  load_balancer {
    target_group_arn = var.canary_target_group_arn
    container_name   = "${var.project_name}-container"
    container_port   = 80
  }

  deployment_maximum_percent         = 200
  deployment_minimum_healthy_percent = 100

  tags = {
    cicd        = var.project_name
    Environment = var.environment
  }
}
