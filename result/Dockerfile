FROM node:20-alpine
WORKDIR /home/carlossobuaro/delivery/B-DOP-200-NAN-2-1-popeye-carlos.so-buaro/result
COPY . .
EXPOSE 80
RUN npm install --production --silent && mv node_modules ../
CMD [ "node", "server.js" ]
