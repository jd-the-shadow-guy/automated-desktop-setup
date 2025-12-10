#!/bin/bash

#Automated Desktop Setup

Default_Apps="git htop tree net-tools firefox"

if [ "$EUID" -ne 0 ];then
	echo "Run this as root.."
	exit 1
fi

read -p "Enter new username: " User_Name

if [ -z "$User_Name" ];then
	echo "Username cannot be empty"
	exit 1
fi

echo "Updating System..."
apt update && apt upgrade -y

echo "Installing Apps..."
apt install -y $Default_Apps > /dev/null 2>&1

Failed_Apps=""
Success_Count=0
Total_Apps=0

for pkg in $Default_Apps;do
	Total_Apps=$((Total_Apps + 1))

	dpkg -s "$pkg" &> /dev/null
	if [ $? -ne 0 ];then
		echo "WARNING: Package '$pkg' failed to install."
		Failed_Apps="$Failed_Apps $pkg"
	else
		Success_Count=$((Success_Count + 1))
	fi
done

if [ -z "$Failed_Apps" ];then
	echo "SUCCESS: All $Total_Apps installed"
else
	echo "WARNING: $Success_Count out of $Total_Apps installed"
	echo "FAILURE: Failed applications: $Failed_Apps"
fi

echo "Creating User..."
useradd -m -s /bin/bash "$User_Name"

if [ $? -eq 0 ];then
	passwd "$User_Name"
	usermod -aG sudo "$User_Name"
	
	if [ $? -eq 0 ];then
		echo "User $User_Name created and granted sudo privileges.."
	else
		echo "Failed to grant sudo to $User_Name.Exiting.."
		exit 1
	fi
else
	echo "Failed to create user $User_Name"
	exit 1
fi

echo "Setting up firewall..."
apt install -y ufw > /dev/null 2>&1

if [ $? -ne 0 ];then
	echo "FAILURE: UFW package installation failed."
else
	ufw default deny incoming
	ufw default allow outgoing
	ufw allow ssh
	ufw enable

	if [ $? -eq 0 ];then
		echo "SUCCESS: UFW firewall enabled and configured."
	else
		echo "FAILURE: UFW configuration failed."
	fi
fi

echo "-- Setup Complete! New user '$User_Name' is ready --"
