# Crowzi dedicated server imajı.
# Derleme bağlamı: Godot'nun "Server" ön ayarıyla dışa aktarılan build/server klasörü.
#   docker build -f server-image/Dockerfile -t crowzi-server build/server
FROM debian:bookworm-slim

RUN useradd --system --create-home --uid 10001 crowzi
WORKDIR /srv/crowzi
COPY --chown=crowzi:crowzi crowzi-server.x86_64 crowzi-server.pck ./
RUN chmod +x crowzi-server.x86_64

USER crowzi
EXPOSE 24565/udp
ENTRYPOINT ["./crowzi-server.x86_64", "--headless", "--"]
CMD ["--server", "--port=24565"]
