FROM ubuntu:22.04
LABEL maintainer="avan"

# A dropped download is retried instead of failing the whole build.
RUN echo 'Acquire::Retries "3";' >/etc/apt/apt.conf.d/80-retries \
	&& printf 'tries = 3\nwaitretry = 5\ntimeout = 60\nretry_connrefused = on\nretry_on_http_error = 429,500,502,503,504\n' >/etc/wgetrc.build
# WGETRC is an ARG, so it is not set in the finished image and wget uses its normal settings there.
# /etc/wgetrc.build stays in the image: clean.sh runs as user tf2 and cannot delete it. Nothing reads it
# once WGETRC is gone. The apt retry file is removed at the end of the big apt RUN instead.
ARG WGETRC=/etc/wgetrc.build

RUN echo steam steam/question select "I AGREE" | debconf-set-selections \
	&& echo steam steam/license note '' | debconf-set-selections \
	&& apt-get -y update \
    && apt-get -y install git curl \
	&& apt-get -y install software-properties-common \
	&& add-apt-repository multiverse \
	&& dpkg --add-architecture i386 \
	&& apt-get update && DEBIAN_FRONTEND=noninteractive apt-get -y install libstdc++6 libcurl3-gnutls wget libncurses5 bzip2 unzip vim nano lib32gcc-s1 lib32stdc++6 steamcmd  \
	&& apt-get install -y --no-install-recommends --no-install-suggests \
		ca-certificates \
		lib32z1 \
		libncurses5:i386 \
		libbz2-1.0:i386 \
		libtinfo5:i386 \
		libcurl3-gnutls:i386 \
	&& apt-get clean && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/* /etc/apt/apt.conf.d/80-retries \
	&& useradd -m tf2 \
	&& su tf2 -c '/usr/games/steamcmd +quit'

USER tf2

ENV USER=tf2
ENV HOME=/home/$USER
ENV SERVER=$HOME/hlserver

ADD --chown=tf2:tf2 tf2_ds.txt update.sh clean.sh tf.sh $SERVER/
RUN chmod +x $SERVER/update.sh \
    $SERVER/clean.sh \
    $SERVER/tf.sh

RUN mkdir -p $SERVER/tf2 \
	&& ln -s /usr/games/steamcmd $SERVER/steamcmd.sh \
	&& $SERVER/update.sh \
	&& $SERVER/clean.sh

EXPOSE 27015/udp 27015/tcp 27021/tcp 27020/udp

WORKDIR /home/$USER/hlserver

ENTRYPOINT ["./tf.sh"]
CMD ["+sv_pure", "1", "+map", "cp_process_f12", "+servercfgfile", "server.cfg", "+maxplayers", "24"]