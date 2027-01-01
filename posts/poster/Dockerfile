# The ethic.domains publisher for DeNS posts (dens_poster.py). Build: docker build -t dens-poster .
FROM python:3.12-slim

COPY requirements.txt /opt/dens-poster/
RUN pip install --no-cache-dir -r /opt/dens-poster/requirements.txt

# The mainnet KZG trusted setup (c-kzg-4844), pinned by hash. test_poster.py checks it reproduces
# real mainnet blob commitments.
ADD --chmod=644 --checksum=sha256:d39b9f2d047cc9dca2de58f264b6a09448ccd34db967881a6713eacacf0f26b7 \
    https://raw.githubusercontent.com/ethereum/c-kzg-4844/main/src/trusted_setup.txt /opt/dens-poster/trusted_setup.txt
COPY dens_poster.py /opt/dens-poster/

RUN useradd --system --uid 10088 --home-dir /data dens-poster && mkdir /data && chown dens-poster /data
USER dens-poster
WORKDIR /data
ENV PYTHONUNBUFFERED=1 POSTER_TRUSTED_SETUP=/opt/dens-poster/trusted_setup.txt POSTER_DB=/data/poster.db
ENTRYPOINT ["python", "/opt/dens-poster/dens_poster.py"]
CMD ["run"]
