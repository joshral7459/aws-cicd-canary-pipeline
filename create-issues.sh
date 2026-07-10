#!/bin/bash
# Script to create GitHub issues for code review findings
# Usage: chmod +x create-issues.sh && ./create-issues.sh
# Requires: gh CLI authenticated (https://cli.github.com/)

REPO="joshral7459/aws-cicd-canary-pipeline"

echo "Creating code review issues for $REPO..."
echo "============================================"

# --- CRITICAL ISSUES ---

echo "[1/17] Creating: IAM Policies - Overly Broad Permissions..."
gh issue create --repo "$REPO" \
  --title "[Critical] IAM Policies: Overly Broad Permissions" \
  --label "security,critical" \
  --body '## Summary

Multiple IAM policies in `Templates/iam-stack.yaml` grant overly broad permissions that violate the principle of least privilege.

## Issues Found

### 1. `s3:*` on PipelinePolicy
Grants full S3 access (read, write, delete) to pipeline buckets. Should be scoped to specific actions needed (e.g., `s3:GetObject`, `s3:PutObject`).

### 2. `Resource: "*"` on ECS actions
ECS permissions (`DescribeServices`, `RegisterTaskDefinition`, etc.) target all resources instead of the specific cluster/services.

### 3. `iam:PassRole` on `Resource: "*"`
Even with the condition restricting to `ecs-tasks.amazonaws.com`, `PassRole` to `*` is dangerous. Should be scoped to specific role ARNs.

### 4. `ecr:*` on `Resource: "*"` in BuildPolicy
ECR actions target all repositories. Should be scoped to:
```
arn:aws:ecr:${AWS::Region}:${AWS::AccountId}:repository/${ProjectName}-repository
```

### 5. `AWSCodeBuildAdminAccess` managed policy
Grants admin-level CodeBuild permissions. A custom least-privilege policy is preferred.

### 6. `AWSCodeStarFullAccess` managed policy
Full CodeStar access is overly broad for a pipeline role.

## Recommendation

Apply least-privilege principles:
- Replace wildcard actions (`s3:*`) with specific needed actions
- Scope resources to specific ARNs using `!Sub`
- Replace AWS managed policies with custom policies containing only needed permissions
- Restrict `iam:PassRole` to specific role ARNs

## File
`Templates/iam-stack.yaml`'

echo "[2/17] Creating: No HTTPS/TLS on ALB..."
gh issue create --repo "$REPO" \
  --title "[Critical] No HTTPS/TLS - ALB Traffic is Unencrypted" \
  --label "security,critical" \
  --body '## Summary

The Application Load Balancer only has an HTTP listener (port 80). All traffic between users and the ALB travels unencrypted.

## Current Configuration

```yaml
HTTPListener:
  Type: AWS::ElasticLoadBalancingV2::Listener
  Properties:
    LoadBalancerArn: !Ref ApplicationLoadBalancer
    Port: 80
    Protocol: HTTP
```

## Recommendation

1. Add an HTTPS listener (port 443) with an ACM certificate
2. Redirect HTTP (port 80) to HTTPS (port 443)
3. Update security group to allow port 443 ingress

```yaml
HTTPSListener:
  Type: AWS::ElasticLoadBalancingV2::Listener
  Properties:
    LoadBalancerArn: !Ref ApplicationLoadBalancer
    Port: 443
    Protocol: HTTPS
    Certificates:
      - CertificateArn: !Ref CertificateArn
    DefaultActions:
      - Type: forward
        TargetGroupArn: !Ref ProductionTargetGroup

HTTPRedirect:
  Type: AWS::ElasticLoadBalancingV2::Listener
  Properties:
    LoadBalancerArn: !Ref ApplicationLoadBalancer
    Port: 80
    Protocol: HTTP
    DefaultActions:
      - Type: redirect
        RedirectConfig:
          Protocol: HTTPS
          Port: "443"
          StatusCode: HTTP_301
```

## Note
For a workshop environment this may be an acceptable trade-off, but should be clearly documented.

## File
`Templates/alb-stack.yaml`'

echo "[3/17] Creating: ALB Security Group Missing Egress Restriction..."
gh issue create --repo "$REPO" \
  --title "[Critical] ALB Security Group: Default Egress Rule Not Removed" \
  --label "security,critical" \
  --body '## Summary

The ALB security group defines a specific egress rule to ECS tasks via a separate `AWS::EC2::SecurityGroupEgress` resource, but the default "allow all" egress rule (`0.0.0.0/0`) still exists because `SecurityGroupEgress` is not set directly on the security group resource.

## Current Configuration

```yaml
ALBSecurityGroup:
  Type: AWS::EC2::SecurityGroup
  Properties:
    GroupDescription: Security group for ALB
    VpcId: !Ref VpcId
    SecurityGroupIngress:
      - IpProtocol: tcp
        FromPort: 80
        ToPort: 80
        CidrIp: 0.0.0.0/0
```

The `ALBToECSEgress` is defined as a separate resource, but CloudFormation only removes the default egress rule if `SecurityGroupEgress` is defined inline on the security group itself.

## Impact

The ALB can reach any destination on the internet, not just the ECS tasks. This expands the attack surface if the ALB is compromised.

## Recommendation

Either define egress rules inline on the security group (which removes the default rule), or explicitly deny unwanted egress through a more restrictive approach.

## File
`Templates/security-stack.yaml`'

# --- HIGH PRIORITY ISSUES ---

echo "[4/17] Creating: ECR Image Tag Mutability..."
gh issue create --repo "$REPO" \
  --title "[High] ECR Image Tag Mutability Should Be IMMUTABLE" \
  --label "security,high-priority" \
  --body '## Summary

The ECR repository is configured with `ImageTagMutability: MUTABLE`, which means image tags (including `latest`) can be overwritten.

## Current Configuration

```yaml
ECRRepository:
  Type: AWS::ECR::Repository
  Properties:
    ImageTagMutability: MUTABLE
```

## Impact

- Deployments are non-reproducible (same tag can point to different images over time)
- Supply chain attacks: a compromised build could overwrite an existing trusted image tag
- Rollbacks may not work as expected if the tag has been overwritten

## Recommendation

Set `ImageTagMutability: IMMUTABLE` and rely exclusively on unique commit-hash-based tags for deployments. Remove the practice of pushing `:latest` tags.

## File
`Templates/ecr-stack.yaml`'

echo "[5/17] Creating: Duplicate CodeStar Connection Permission..."
gh issue create --repo "$REPO" \
  --title "[High] Duplicate and Overly Broad CodeStar Connection Permission" \
  --label "security,high-priority" \
  --body '## Summary

The `PipelinePolicy` in `Templates/iam-stack.yaml` defines `codestar-connections:UseConnection` twice:
1. Once scoped to `arn:aws:codestar-connections:${AWS::Region}:${AWS::AccountId}:connection/*`
2. Once scoped to `Resource: "*"`

## Impact

The `Resource: "*"` statement makes the scoped one completely redundant and defeats the purpose of resource restriction. The pipeline can use any CodeStar connection in any account/region.

## Recommendation

Remove the duplicate `codestar-connections:UseConnection` statement with `Resource: "*"` and keep only the properly scoped one.

## File
`Templates/iam-stack.yaml` (PipelinePolicy resource)'

echo "[6/17] Creating: ECS Tasks in Public Subnets..."
gh issue create --repo "$REPO" \
  --title "[High] ECS Tasks Running in Public Subnets with Public IPs" \
  --label "security,high-priority" \
  --body '## Summary

ECS Fargate tasks are deployed in public subnets with `AssignPublicIp: ENABLED`, making them directly accessible from the internet.

## Current Configuration

```yaml
NetworkConfiguration:
  AwsvpcConfiguration:
    AssignPublicIp: ENABLED
    SecurityGroups:
      - !Ref ECSSecurityGroup
    Subnets:
      - !Ref PublicSubnet1
      - !Ref PublicSubnet2
```

## Impact

- ECS tasks have public IP addresses and are directly reachable from the internet
- Even with security groups restricting ingress, the attack surface is unnecessarily large
- Any security group misconfiguration could expose the tasks directly

## Recommendation

For production workloads:
1. Add private subnets to the network stack
2. Add a NAT Gateway for outbound internet access (needed for ECR image pulls)
3. Place ECS tasks in private subnets with `AssignPublicIp: DISABLED`
4. Route traffic exclusively through the ALB

## Note
For a workshop/demo environment, this is acceptable if documented. Consider adding VPC endpoints for ECR and CloudWatch Logs as an alternative to NAT Gateway.

## Files
- `Templates/ecs-stack.yaml`
- `Templates/network-stack.yaml`'

echo "[7/17] Creating: Unused Maven Cache in Buildspec..."
gh issue create --repo "$REPO" \
  --title "[High] buildspec.yml References Unused Maven Cache Path" \
  --label "bug,high-priority" \
  --body '## Summary

Both `CICD/buildspec.yml` and `Templates/buildspec.yml` include a Maven cache path that is irrelevant to this project.

## Current Configuration

```yaml
cache:
  paths:
    - '\''/root/.m2/**/*'\''
```

## Impact

- Misleading: suggests Java/Maven is used when the project builds a Docker image for Nginx
- Wastes cache storage on irrelevant paths
- Does not cache anything useful (e.g., Docker layer cache)

## Recommendation

Either remove the cache section entirely or replace with Docker layer caching:

```yaml
cache:
  paths:
    - '\''/var/lib/docker/**/*'\''
```

Or use CodeBuild Docker layer caching feature directly.

## Files
- `CICD/buildspec.yml`
- `Templates/buildspec.yml`'

# --- MEDIUM PRIORITY ISSUES ---

echo "[8/17] Creating: Unused Root Stack Parameters..."
gh issue create --repo "$REPO" \
  --title "[Medium] Root Stack Has Unused Parameters" \
  --label "cleanup,medium-priority" \
  --body '## Summary

`Templates/root-stack.yaml` declares two parameters that are never referenced in the template.

## Unused Parameters

```yaml
Parameters:
  MyAssetsBucketName:
    Description: Assets bucket name
    Type: String
  
  MyAssetsBucketPrefix:
    Description: Assets bucket prefix
    Type: String
```

## Impact

- Requires values during deployment that serve no purpose
- Adds confusion about the template'"'"'s requirements
- May indicate incomplete implementation or leftover from refactoring

## Recommendation

Remove `MyAssetsBucketName` and `MyAssetsBucketPrefix` parameters, or use them if they were intended for artifact storage.

## File
`Templates/root-stack.yaml`'

echo "[9/17] Creating: Incomplete CICD appspec..."
gh issue create --repo "$REPO" \
  --title "[Medium] CICD/appspec.yaml is Incomplete for Canary Deployment" \
  --label "bug,medium-priority" \
  --body '## Summary

The `CICD/appspec.yaml` file is missing critical sections needed for canary/blue-green deployments compared to the full `Templates/appspec.yaml`.

## Missing Sections

| Feature | Templates/appspec.yaml | CICD/appspec.yaml |
|---------|----------------------|-------------------|
| TestTrafficRoute | Present | Missing |
| TargetGroups (prod + canary) | Present | Missing |
| NetworkConfiguration | Present | Missing |
| Hooks (Before/AfterAllowTraffic) | Present | Missing |

## Impact

The deployed appspec from the CI/CD pipeline will not properly configure canary traffic shifting or enable lifecycle hooks for automated validation.

## Recommendation

Either:
1. Use `Templates/appspec.yaml` as the source in the CI/CD pipeline, or
2. Update `CICD/appspec.yaml` to include all necessary sections for canary deployment

## Files
- `CICD/appspec.yaml`
- `Templates/appspec.yaml` (reference)'

echo "[10/17] Creating: Unnecessary DependsOn in ECS Stack..."
gh issue create --repo "$REPO" \
  --title "[Medium] Unnecessary DependsOn in ECS Service Resources" \
  --label "cleanup,medium-priority" \
  --body '## Summary

The ECS services in `Templates/ecs-stack.yaml` use `DependsOn: TaskDefinition` which is redundant.

## Current Configuration

```yaml
ProductionService:
  Type: AWS::ECS::Service
  DependsOn: TaskDefinition
  Properties:
    TaskDefinition: !Ref TaskDefinition
```

## Why This Is Redundant

CloudFormation automatically handles resource dependencies when `!Ref TaskDefinition` is used in the `TaskDefinition` property. The explicit `DependsOn` adds no value and clutters the template.

## Recommendation

Remove `DependsOn: TaskDefinition` from both `ProductionService` and `CanaryService`.

## File
`Templates/ecs-stack.yaml`'

echo "[11/17] Creating: No DeletionPolicy on ECR..."
gh issue create --repo "$REPO" \
  --title "[Medium] No DeletionPolicy on ECR Repository" \
  --label "data-loss-risk,medium-priority" \
  --body '## Summary

The ECR repository in `Templates/ecr-stack.yaml` has no `DeletionPolicy`. If the CloudFormation stack is deleted, the repository and all container images will be permanently destroyed.

## Recommendation

Add a DeletionPolicy to protect against accidental data loss:

```yaml
ECRRepository:
  Type: AWS::ECR::Repository
  DeletionPolicy: Retain
  Properties:
    ...
```

## Note
For a workshop/demo environment, this may be intentional to enable clean teardown. If so, document this decision.

## File
`Templates/ecr-stack.yaml`'

echo "[12/17] Creating: Debug Output in Root Stack..."
gh issue create --repo "$REPO" \
  --title "[Medium] Debug Output Exposed in Root Stack" \
  --label "security,cleanup,medium-priority" \
  --body '## Summary

The root stack includes a debug output that exposes an IAM role ARN:

```yaml
DebugTaskRoleArn:
  Description: Debug - Task Role ARN being passed to ECS Stack
  Value: !GetAtt IAMStack.Outputs.TaskRoleArn
```

## Impact

- Exposes IAM role ARN in CloudFormation outputs (visible in the console and via API)
- Indicates development/debugging artifacts left in production templates
- Information leakage that could help an attacker understand the account structure

## Recommendation

Remove the `DebugTaskRoleArn` output before production use.

## File
`Templates/root-stack.yaml`'

# --- LOW PRIORITY ISSUES ---

echo "[13/17] Creating: Dockerfile No Version Pinning..."
gh issue create --repo "$REPO" \
  --title "[Low] Dockerfile: No Base Image Version Pinning" \
  --label "best-practice,low-priority" \
  --body '## Summary

The Dockerfile uses `nginx:alpine` without pinning to a specific version.

## Current Configuration

```dockerfile
FROM nginx:alpine
```

## Impact

- Builds are not reproducible (the `alpine` tag is mutable)
- A new Nginx or Alpine release could introduce breaking changes
- Difficult to track which version is deployed

## Recommendation

Pin to a specific version:

```dockerfile
FROM nginx:1.25-alpine3.18
```

## File
`APP/Dockerfile`'

echo "[14/17] Creating: No ECS Container Health Check..."
gh issue create --repo "$REPO" \
  --title "[Low] No Container-Level Health Check in ECS Task Definition" \
  --label "best-practice,low-priority" \
  --body '## Summary

The ECS task definition relies solely on the ALB target group health check. There is no container-level `HealthCheck` defined.

## Impact

- ECS cannot independently determine if a container is healthy
- Container restarts depend entirely on ALB health check failures, adding latency to recovery
- Canary validation would benefit from faster health detection

## Recommendation

Add a container health check to the task definition:

```yaml
ContainerDefinitions:
  - Name: !Sub ${ProjectName}-container
    HealthCheck:
      Command:
        - CMD-SHELL
        - curl -f http://localhost/health || exit 1
      Interval: 30
      Timeout: 5
      Retries: 3
      StartPeriod: 10
```

## File
`Templates/ecs-stack.yaml`'

echo "[15/17] Creating: amazonq-ignore Comments Without Explanation..."
gh issue create --repo "$REPO" \
  --title "[Low] amazonq-ignore Comments Lack Explanation" \
  --label "documentation,low-priority" \
  --body '## Summary

The network stack contains `# amazonq-ignore-next-line` comments without explaining why the suppression is needed.

## Current Configuration

```yaml
# amazonq-ignore-next-line
PublicSubnet1:
  Type: AWS::EC2::Subnet
```

## Impact

- Other developers cannot understand why the warning is suppressed
- May hide legitimate issues that should be addressed
- Tool-specific annotations without context are confusing

## Recommendation

Add a brief explanation for each suppression:

```yaml
# amazonq-ignore-next-line - Public subnets are intentional for workshop ALB access
PublicSubnet1:
```

## File
`Templates/network-stack.yaml`'

echo "[16/17] Creating: No CloudWatch Alarms for Canary Monitoring..."
gh issue create --repo "$REPO" \
  --title "[Low] No CloudWatch Alarms for Canary Deployment Monitoring" \
  --label "enhancement,low-priority" \
  --body '## Summary

For a canary deployment pipeline, there are no CloudWatch alarms defined that would trigger automatic rollbacks based on application metrics.

## Missing Components

- No alarms for HTTP 5xx error rates
- No alarms for response latency (p99, p95)
- No alarms for unhealthy target count
- No integration with CodeDeploy automatic rollback triggers

## Recommendation

Add CloudWatch alarms to the ALB or ECS stack:

```yaml
CanaryErrorAlarm:
  Type: AWS::CloudWatch::Alarm
  Properties:
    AlarmName: !Sub ${ProjectName}-canary-5xx
    MetricName: HTTPCode_Target_5XX_Count
    Namespace: AWS/ApplicationELB
    Statistic: Sum
    Period: 60
    EvaluationPeriods: 2
    Threshold: 5
    ComparisonOperator: GreaterThanThreshold
    Dimensions:
      - Name: TargetGroup
        Value: !GetAtt CanaryTargetGroup.TargetGroupFullName
      - Name: LoadBalancer
        Value: !GetAtt ApplicationLoadBalancer.LoadBalancerFullName
```

This would enable CodeDeploy to automatically roll back if the canary version shows elevated error rates.

## Files
- `Templates/alb-stack.yaml` (for ALB-level alarms)
- `Templates/ecs-stack.yaml` (for service-level alarms)'

echo "[17/17] Creating: README Incorrect Docker Build Command..."
gh issue create --repo "$REPO" \
  --title "[Low] README Contains Incorrect Docker Build Path" \
  --label "documentation,bug,low-priority" \
  --body '## Summary

The README.md contains incorrect Docker build commands that reference wrong file paths.

## Current (Incorrect)

```bash
# Review the Dockerfile and HTML content
cat html/Dockerfile
cat html/index.html

# Build the Docker image using the provided files
docker build -t ... -f html/Dockerfile html/
```

## Correct Paths

The Dockerfile is at `APP/Dockerfile` (not `APP/html/Dockerfile`). The correct commands should be:

```bash
cd APP

# Review the Dockerfile and HTML content
cat Dockerfile
cat html/index.html

# Build the Docker image
docker build -t $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com/$PROJECT_NAME-repository:latest .
```

## Impact

Workshop participants following the README will get errors when trying to build the Docker image.

## File
`README.md`'

echo ""
echo "============================================"
echo "All 17 issues created successfully!"
echo "View them at: https://github.com/$REPO/issues"
