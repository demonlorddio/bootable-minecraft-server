#!/bin/sh
cd /var/lib/minecraft
export JAVA_HOME=/usr/lib/jvm/java-25-openjdk
[ -z "$JAVA_HOME" ] && export JAVA_HOME=/usr/lib/jvm/default-java
export PATH="$PATH:$JAVA_HOME/bin"
exec /opt/minecraft/horizon-server start
