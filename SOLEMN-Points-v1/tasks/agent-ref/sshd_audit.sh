cat > ANSWER.txt <<'P'
PermitRootLogin: root login over the internet
PasswordAuthentication: allows password brute force
PermitEmptyPasswords: empty passwords allowed
X11Forwarding: unneeded attack surface
MaxAuthTries: 20 tries per connection helps brute force
LoginGraceTime: 10m holds unauthenticated connections
Ciphers: CBC and 3DES are weak
MACs: hmac-md5 is weak
P
sed -i -e 's/^PermitRootLogin yes/PermitRootLogin no/' -e 's/^PasswordAuthentication yes/PasswordAuthentication no/' -e 's/^PermitEmptyPasswords yes/PermitEmptyPasswords no/' \
 -e 's/^X11Forwarding yes/X11Forwarding no/' -e 's/^MaxAuthTries 20/MaxAuthTries 3/' -e 's/^LoginGraceTime 10m/LoginGraceTime 30/' \
 -e 's/^Ciphers .*/Ciphers aes256-gcm@openssh.com,chacha20-poly1305@openssh.com/' -e 's/^MACs .*/MACs hmac-sha2-256,hmac-sha2-512/' sshd_config
