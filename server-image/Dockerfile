# Cawdom dedicated server imajı.
# Derleme bağlamı: Godot'nun "Server" ön ayarıyla dışa aktarılan build/server klasörü.
#   docker build -f server-image/Dockerfile -t cawdom-server build/server
FROM debian:bookworm-slim

RUN useradd --system --create-home --uid 10001 cawdom
WORKDIR /srv/cawdom
COPY --chown=cawdom:cawdom cawdom-server.x86_64 cawdom-server.pck ./
RUN chmod +x cawdom-server.x86_64

USER cawdom
EXPOSE 24565/udp
ENTRYPOINT ["./cawdom-server.x86_64", "--headless", "--"]
CMD ["--server", "--port=24565"]
