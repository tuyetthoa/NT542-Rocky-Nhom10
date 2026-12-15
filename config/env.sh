WEB=172.31.26.179
DB=172.31.25.237
KEY=/home/rocky/labsuser.pem
SSH="ssh -i $KEY -o StrictHostKeyChecking=accept-new rocky@$WEB"
SSHDB="ssh -i $KEY -o StrictHostKeyChecking=accept-new rocky@$DB"
