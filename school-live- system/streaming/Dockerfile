FROM ossrs/srs:5
COPY conf/srs.conf /usr/local/srs/conf/srs.conf
EXPOSE 1935 8080 1985 8000
CMD ["/usr/local/srs/objs/srs", "-c", "/usr/local/srs/conf/srs.conf"]