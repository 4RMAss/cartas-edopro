# Multirole (https://github.com/DyXel/Multirole, AGPL-3.0) con la reconexión del servidor
# "Anime Server by 4RMAss" (multirole/reconexion.patch).
# Igual que el Dockerfile de Multirole, pero sobre Alpine 3.22 (la versión estable) y sin
# TCMalloc, que ya no está en Alpine. Las librerías que necesita el programa se detectan al
# compilar y se instalan solo esas.
FROM alpine:3.22 AS built
RUN apk add --no-cache boost-dev fmt-dev g++ libgit2-dev meson ninja openssl-dev \
		sqlite-dev pkgconf && \
	(apk add --no-cache scanelf || apk add --no-cache pax-utils)
WORKDIR /root/multirole-src
COPY src/ ./src/
COPY meson.build .
COPY meson_options.txt .
RUN meson setup build -Doptimization=3 -Ddebug=false -Db_lto=true -Db_pie=true \
		-Dcpp_link_args="-static-libstdc++" -Duse_tcmalloc=disabled -Dfmt_ho=true && \
	meson compile -C build && \
	strip --strip-unneeded build/hornet build/multirole && \
	scanelf --needed --nobanner --format '%n#p' build/hornet build/multirole | \
		tr ',' '\n' | sed '/^$/d' | sort -u | sed 's/^/so:/' > /root/deps.txt && \
	cat /root/deps.txt

FROM alpine:3.22
COPY --from=built /root/deps.txt /tmp/deps.txt
RUN apk add --no-cache ca-certificates $(cat /tmp/deps.txt) && rm -f /tmp/deps.txt
WORKDIR /multirole
COPY etc/config.json .
COPY util/area-zero.sh .
COPY --from=built /root/multirole-src/build/hornet .
COPY --from=built /root/multirole-src/build/multirole .
EXPOSE 7922 7911 34343 62672 49382 43632
CMD [ "./area-zero.sh" ]
