# KBOS development image: the Vite dev server with HMR, proxying the
# /llm API paths to the backend (see vite.config.js).
#
#   podman build -t kbos-dev -f Dockerfile.app .
#   podman run --rm -p 5173:5173 -e KBOS_PROXY_TARGET=http://host.containers.internal:8080 kbos-dev

# pull official base image
FROM node:22.22.1-trixie

# set working directory
WORKDIR /app

# add `/app/node_modules/.bin` to $PATH
ENV PATH /app/node_modules/.bin:$PATH

# install app dependencies
COPY ./package.json ./
COPY ./package-lock.json ./
RUN npm ci

# add app (.dockerignore keeps node_modules and .git out of the context)
COPY ./ ./

EXPOSE 5173

# start app (--host so the port is reachable from outside the container)
CMD ["npm", "run", "dev", "--", "--host", "0.0.0.0"]