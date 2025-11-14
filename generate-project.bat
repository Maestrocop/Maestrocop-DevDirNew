@echo off
echo Creating Event Directory Project structure...

:: Create folders
mkdir src
mkdir src\pages
mkdir src\components
mkdir src\lib
mkdir prisma

:: Create package.json
echo { > package.json
echo   "name": "event-directory-starter", >> package.json
echo   "version": "0.1.0", >> package.json
echo   "private": true, >> package.json
echo   "scripts": { >> package.json
echo     "dev": "next dev -p 3000", >> package.json
echo     "build": "next build", >> package.json
echo     "start": "next start -p 3000", >> package.json
echo     "lint": "next lint", >> package.json
echo     "prisma:migrate": "prisma migrate dev --name init", >> package.json
echo     "prisma:generate": "prisma generate", >> package.json
echo     "prisma:seed": "ts-node --transpile-only prisma/seed.ts" >> package.json
echo   }, >> package.json
echo   "dependencies": { >> package.json
echo     "next": "14.3.0", >> package.json
echo     "next-auth": "^4.24.13", >> package.json
echo     "react": "18.2.0", >> package.json
echo     "react-dom": "18.2.0", >> package.json
echo     "@prisma/client": "^5.0.0", >> package.json
echo     "@supabase/supabase-js": "^2.0.0", >> package.json
echo     "axios": "^1.4.0", >> package.json
echo     "stripe": "^12.11.0" >> package.json
echo   }, >> package.json
echo   "devDependencies": { >> package.json
echo     "typescript": "5.9.6", >> package.json
echo     "ts-node": "^10.9.1", >> package.json
echo     "prisma": "^5.0.0", >> package.json
echo     "tailwindcss": "^3.5.0", >> package.json
echo     "autoprefixer": "^10.4.14", >> package.json
echo     "postcss": "^8.4.32", >> package.json
echo     "@types/react": "18.2.39", >> package.json
echo     "@types/node": "20.6.2", >> package.json
echo     "formidable": "^4.2.1" >> package.json
echo   } >> package.json
echo } >> package.json

:: Create placeholder files
echo > tsconfig.json
echo > tailwind.config.js
echo > next.config.js
echo > .env.example
echo > prisma\schema.prisma
echo > prisma\seed.ts
echo > src\pages\_app.tsx
echo > src\pages\index.tsx
echo > src\components\README
echo > src\lib\prisma.ts

echo Project structure created successfully!
echo Now run: npm install --legacy-peer-deps
pause
