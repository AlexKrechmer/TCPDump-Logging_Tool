#!/bin/bash

export SSLKEYLOGFILE="$HOME/Documents/Github Projects/TCPDump_Logging_Tool/sslkeys"

/usr/bin/google-chrome --profile-directory="Default" --new-window https://apod.nasa.gov &

sleep 5

sudo tcpdump host apod.nasa.gov -w capture.pcap -G 600 -C 1