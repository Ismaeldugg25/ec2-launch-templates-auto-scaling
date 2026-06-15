#!/bin/bash
yum update -y
yum install -y httpd

cat > /var/www/html/index.html << 'HTML'
<!DOCTYPE html>
<html>
<head><title>Auto Scaling Demo</title></head>
<body>
    <h1>Auto Scaling Demo - ${environment}</h1>
    <p>Hostname: $(hostname -f)</p>
    <p>Instance ID: $(curl -s http://169.254.169.254/latest/meta-data/instance-id)</p>
    <p>Availability Zone: $(curl -s http://169.254.169.254/latest/meta-data/placement/availability-zone)</p>
    <p>Launch Time: $(date)</p>
</body>
</html>
HTML

sed -i "s/\${environment}/${environment}/g" /var/www/html/index.html
systemctl start httpd
systemctl enable httpd
echo "$(date): User data script completed" >> /var/log/user-data.log
