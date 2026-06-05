const express = require('express');
const mysql = require('mysql2/promise');
const cors = require('cors');

const app = express();
const port = process.env.PORT || 3000;

app.use(cors());
app.use(express.json());

// Configuración de la conexión a la base de datos MySQL
const dbConfig = {
    host: process.env.DB_HOST,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME,
    port: 3306,
    ssl: {
        rejectUnauthorized: false // Necesario para Azure MySQL Flexible Server
    }
};

app.get('/api/health', (req, res) => {
    res.json({ status: 'ok', message: 'Backend is running' });
});

app.get('/api/data', async (req, res) => {
    try {
        const connection = await mysql.createConnection(dbConfig);
        const [rows] = await connection.execute('SELECT * FROM usuarios');
        await connection.end();
        
        res.json({
            success: true,
            source: 'Azure MySQL Flexible Server',
            data: rows
        });
    } catch (error) {
        console.error('Error connecting to database:', error);
        res.status(500).json({
            success: false,
            message: 'Error connecting to database',
            error: error.message
        });
    }
});

app.listen(port, () => {
    console.log(`Backend API listening on port ${port}`);
});
