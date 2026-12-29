#!/bin/sh

#========================================================
## Script Name:		upload_pic_ftp.sh
## Decription: 		Upload latest image to HA server
## Instructions:	Use your own server IP and Credentials
## Contributed:		whoamiTM
#=========================================================




# Publish MQTT/Upload FTP
# On every button press of the Doorbell:
#  - Uploads the latest Image over FTP
#  - Sends ring bell command over MQTT
#
# Edit fields for Username and Password and change 
# local IP address & port to point at your MQTT Broker
# and HA Server




# Today's date - such dir should be created for alarm pics
DIR=`date +%Y-%m-%d`
#DIR="2023-01-10" # test date

# Alarm picture storage
PTH="/mnt/disc1/npc/push/alarm"

# Wait until snapshot is ready
#/mnt/disc1/busybox sleep 5

# Find latest image in the current date folder
LATEST=`ls -t ${PTH}/${DIR} | /mnt/disc1/busybox head -1`

# Full filename with path
FILE=${PTH}/${DIR}/${LATEST}


# Home Assistant credentials
# HA server IP
HA_SERVER_IP="your_ha_server_ip"
# Username for HA
HA_USER="your_ha_username"
# Password for HA
HA_PWD="your_ha_password"


# Send latest image. Use your own server path
ftpput -u ${HA_USER} -p ${HA_PWD} ${HA_SERVER_IP} /share/DoorbellCam/${LATEST} ${FILE}




# MQTT credentials
# Username for MQTT
MQTT_USER="your_mqtt_username"
# Password for MQTT
MQTT_PWD="your_mqtt_password"
# MQTT server IP
MQTT_SERVER_IP="your_mqtt_server_ip"


# Set your own MQTT topic/message
/mnt/disc1/UTILITIES/mosquitto_pub -h ${MQTT_SERVER_IP} -p 1883 -u ${MQTT_USER} -P ${MQTT_PWD} -t "tasmota/chime/cmnd/POWER" -m "ON"
# Uncomment for logging
# echo $line >> /mnt/disc1/monitoring.log
# echo "----end line----" >> /mnt/disc1/monitoring.log



# Direct notifications
# If you prefer your Doorbell notifies you directly
# bypassing the Home Assistant notifications
# uncomment notification methods below:


# Sends a Telegram notifiction with an image attachment.
# /mnt/disc1/MONITORING/send_pic_telegram.sh

# Sends a PushOver notifiction with an image attachment.
# /mnt/disc1/MONITORING/pushover.sh




exit 0