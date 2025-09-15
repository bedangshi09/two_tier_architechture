# ---- Build Stage ----
FROM node:20 AS build

WORKDIR /app
COPY package*.json ./
RUN npm install
COPY . .
RUN npm run build

# ---- Production Stage ----
FROM node:20 AS prod

WORKDIR /app

# Install serve globally
RUN npm install -g serve

# Copy only the build output
COPY --from=build /app/build ./build

# Expose frontend port
EXPOSE 3000

# Start React build with serve
CMD ["serve", "-s", "build", "-l", "3000"]
