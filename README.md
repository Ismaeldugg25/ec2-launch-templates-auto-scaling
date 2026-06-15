<img width="977" height="522" alt="ec2 asg" src="https://github.com/user-attachments/assets/060a9b13-6ade-4af6-845d-b8b44f4efd95" />

Built and deployed a fully automated EC2 scaling infrastructure using Terraform.

The setup uses a Launch Template as a server blueprint, an Auto Scaling Group that maintains a fleet of EC2 instances across multiple Availability Zones, and a Target Tracking Policy that automatically adds or removes servers when CPU crosses 70%. A CloudWatch Dashboard gives real-time visibility into the fleet.

### **Problem**

Many applications experience unpredictable traffic patterns that require manual instance scaling to maintain performance during peak times. Manual scaling leads to either over-provisioned resources during low traffic periods, resulting in unnecessary costs, or under-provisioned resources during high demand, causing poor user experience. Traditional launch configurations lack versioning capabilities and modern EC2 features, making infrastructure management complex and error-prone.

Imagine you work at a company with an e-commerce website. On a normal Tuesday morning, you have 2 servers running fine. Then Black Friday hits and traffic explodes 10x. Without Auto Scaling, either:

- You manually spin up servers (slow, error-prone, you're woken up at 3am)
- You pre-provision 10 servers all year "just in case" (expensive — you're paying for servers doing nothing)

Auto Scaling solves this automatically. It watches your traffic and adds/removes servers on its own.

### **Solution**

This recipe demonstrates how to create reusable EC2 launch templates and configure Auto Scaling groups to automatically manage instance capacity based on CloudWatch metrics. Launch templates provide versioning support and access to the latest EC2 features, while Auto Scaling automatically adjusts capacity based on demand, ensuring optimal performance and cost efficiency through automated instance management.

### **Architecture Diagram**

<img width="968" height="635" alt="image-10" src="https://github.com/user-attachments/assets/57f21961-798d-47aa-aac4-01e17da0fd13" />


### Tools & Services Used

- Amazon EC2
- EC2 Launch Templates
- AWS Auto Scaling
- Amazon CloudWatch
- AWS IAM
- Terraform
- AWS CLI

### **Terraform Deployment**

This project was deployed entirely using Terraform. All AWS resources were defined as code, planned, and applied without manually clicking through the AWS Console.

| File | Purpose |
| --- | --- |
| `main.tf` | Defines all AWS resources |
| `variables.tf` | Declares all input variables |
| `outputs.tf` | Displays resource info after deployment |
| `versions.tf` | Specifies Terraform and provider versions |
| `user_data.sh` | Startup script injected into EC2 instances on launch |

### Steps


### 1. Security Group for EC2 Instances

A dedicated security group is created for all instances in the Auto Scaling group. It allows inbound HTTP traffic on port 80 for the web server and SSH on port 22 for management. All outbound traffic is allowed. The `create_before_destroy` lifecycle rule ensures zero downtime when the security group needs to be replaced.

<img width="577" height="731" alt="image-11" src="https://github.com/user-attachments/assets/66542e27-95ae-4a47-ae3c-7a97bba3ae00" />


### 2. IAM Role and Instance Profile

EC2 instances are given an IAM role with two AWS managed policies attached. The `CloudWatchAgentServerPolicy`allows instances to send metrics and logs to CloudWatch. The `AmazonSSMManagedInstanceCore` allows connecting to instances securely via AWS Systems Manager Session Manager without needing SSH. An instance profile wraps the role so EC2 can use it.

<img width="718" height="364" alt="image-12" src="https://github.com/user-attachments/assets/815d05ba-d1a8-415a-bfaa-e66dc8126473" />

<img width="638" height="203" alt="image-13" src="https://github.com/user-attachments/assets/fdd3e68d-99e5-4d11-894a-59927e76b35e" />


### 3. Launch Template with User Data

The launch template is the blueprint that the Auto Scaling group uses to launch every new instance. It defines the AMI (latest Amazon Linux 2, fetched dynamically), instance type (t2.micro), security group, IAM instance profile, and whether to assign a public IP. A `user_data.sh` script is base64-encoded and injected into every instance on boot. It installs Apache and creates a simple HTML page showing the instance hostname, ID, availability zone, and launch time.

<img width="480" height="770" alt="image-14" src="https://github.com/user-attachments/assets/052d6340-8d05-491a-bcd4-a4a13d3b439c" />


### 4. Auto Scaling Group

The Auto Scaling group manages the fleet of EC2 instances. It is configured with a minimum of 1 instance, a maximum of 4, and a desired capacity of 2. Instances are distributed across all available subnets in the default VPC, which span multiple Availability Zones for high availability. A `Rolling` instance refresh strategy is enabled so that any update to the launch template automatically replaces instances without downtime, keeping at least 50% healthy at all times. CloudWatch metrics are enabled directly on the ASG with 1-minute granularity.

<img width="443" height="707" alt="image-15" src="https://github.com/user-attachments/assets/ec790ed8-6900-4689-986d-c6c395141805" />

<img width="350" height="455" alt="image-16" src="https://github.com/user-attachments/assets/0ce51d43-0999-4389-aa64-71421d5e2596" />



### 5. Target Tracking Scaling Policy

A target tracking scaling policy is attached to the Auto Scaling group. It monitors average CPU utilization across all instances and automatically adds or removes instances to keep CPU near the 70% target. This is simpler and more responsive than threshold-based scaling. AWS calculates the scaling math automatically. No manual alarm configuration is needed.

<img width="599" height="293" alt="image-17" src="https://github.com/user-attachments/assets/7ec7e89a-99e0-4025-ac87-df07373a8bca" />

### 6. CloudWatch Dashboard

A CloudWatch dashboard is created automatically by Terraform with two graphs. The first shows ASG metrics: desired capacity, in-service instances, min and max size. The second shows average CPU utilization across all instances in the group. This gives a single view to monitor the health and scaling behaviour of the entire fleet.

<img width="970" height="792" alt="image-18" src="https://github.com/user-attachments/assets/1a0b641e-2647-4371-9b1f-1090c57963b8" />


### Validation & Testing


**1. Verify ASG status and instance count**

Expected output: Min=1, Max=4, Desired=2, Instances=2

<img width="717" height="255" alt="image-19" src="https://github.com/user-attachments/assets/ccc0ab8b-3f94-4b9b-9173-42b0b46eea77" />


**2. Verify instances are running with public IPs**

Expected output: 2 instances in `running` state with public IP addresses assigned

<img width="656" height="159" alt="image-20" src="https://github.com/user-attachments/assets/6386602f-a6e3-4d3e-a8ba-a6af08ce0c3e" />


**3. Test web server on each instance**

Expected output: HTML page returned from each instance showing different hostnames and availability zones, confirming they are separate servers in different AZs

<img width="701" height="294" alt="image-21" src="https://github.com/user-attachments/assets/0c8c74fd-2032-4f23-a205-95a9a11e5188" />


**4. Verify scaling policy is active**

Expected output: Target tracking policy visible with 70.0% CPU utilization target

<img width="642" height="144" alt="image-22" src="https://github.com/user-attachments/assets/0a7f3920-4f1d-40f0-99b9-6349b52ae911" />


**5. Verify CloudWatch metrics are being collected**

Expected output: List of metrics including `GroupDesiredCapacity`, `GroupInServiceInstances`, `GroupMinSize`, `GroupMaxSize` and others

<img width="622" height="256" alt="image-23" src="https://github.com/user-attachments/assets/80abb378-8b34-48fc-8534-6c721c2d05ba" />


### Links
