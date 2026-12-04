require("dotenv").config();

const express = require("express");
const mysql = require("mysql2/promise");
const cors = require("cors");
const bcrypt = require("bcryptjs");
const jwt = require("jsonwebtoken");

const app = express();
const PORT = Number(process.env.PORT || 3000);

app.use(cors());
app.use(express.json({ limit: "1mb" }));

// --------------------------------------------------
// DATABASE CONNECTION — TiDB Cloud
// --------------------------------------------------

const pool = mysql.createPool({
  host: process.env.TIDB_HOST || process.env.DB_HOST,
  port: Number(process.env.TIDB_PORT || process.env.DB_PORT || 4000),
  user: process.env.TIDB_USER || process.env.DB_USER,
  password: process.env.TIDB_PASSWORD || process.env.DB_PASSWORD,
  database:
    process.env.TIDB_DATABASE ||
    process.env.DB_NAME ||
    "dessert_recipe_db",
  ssl: { minVersion: "TLSv1.2" },
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
});

// --------------------------------------------------
// HELPERS
// --------------------------------------------------

function createToken(payload) {
  return jwt.sign(payload, process.env.JWT_SECRET, {
    expiresIn: "7d",
  });
}

function authenticateToken(req, res, next) {
  const header = req.headers.authorization;
  const token = header?.startsWith("Bearer ")
    ? header.slice(7)
    : null;

  if (!token) {
    return res.status(401).json({
      message: "Login required.",
    });
  }

  if (!process.env.JWT_SECRET) {
    return res.status(500).json({
      message: "JWT_SECRET is not configured.",
    });
  }

  try {
    req.user = jwt.verify(token, process.env.JWT_SECRET);
    next();
  } catch {
    return res.status(401).json({
      message: "Invalid or expired token.",
    });
  }
}

function requireAdmin(req, res, next) {
  if (req.user?.role !== "admin") {
    return res.status(403).json({
      message: "Administrator access required.",
    });
  }

  next();
}

function validEmail(email) {
  return (
    typeof email === "string" &&
    /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim())
  );
}

function publicUser(user) {
  return {
    id: user.id,
    name: user.name,
    email: user.email,
    avatar_url: user.avatar_url || null,
    created_at: user.created_at,
  };
}

// --------------------------------------------------
// HOME AND DATABASE CHECK
// --------------------------------------------------

app.get("/", (req, res) => {
  res.json({
    message: "Dessert Recipe API is running.",
  });
});

app.get("/api/db-check", async (req, res) => {
  try {
    const [rows] = await pool.query(
      "SELECT DATABASE() AS database_name"
    );

    res.json({
      connected: true,
      database: rows[0].database_name,
    });
  } catch (error) {
    console.error("Database check failed:", error.message);

    res.status(500).json({
      connected: false,
      message: "Database connection failed.",
    });
  }
});

// --------------------------------------------------
// RECIPES — READ ONLY
// --------------------------------------------------

app.get("/api/recipes", async (req, res) => {
  try {
    const [recipes] = await pool.query(
      `SELECT id, name, category, image_url,
              preparation_minutes, difficulty,
              ingredients, instructions, created_at
       FROM recipes
       ORDER BY id ASC`
    );

    res.json(recipes);
  } catch (error) {
    console.error("Get recipes failed:", error.message);

    res.status(500).json({
      message: "Could not load recipes.",
    });
  }
});

app.get("/api/recipes/:id", async (req, res) => {
  try {
    const id = Number(req.params.id);

    if (!Number.isInteger(id) || id < 1) {
      return res.status(400).json({
        message: "Invalid recipe ID.",
      });
    }

    const [rows] = await pool.execute(
      `SELECT id, name, category, image_url,
              preparation_minutes, difficulty,
              ingredients, instructions, created_at
       FROM recipes
       WHERE id = ?`,
      [id]
    );

    if (rows.length === 0) {
      return res.status(404).json({
        message: "Recipe not found.",
      });
    }

    res.json(rows[0]);
  } catch (error) {
    console.error("Get recipe failed:", error.message);

    res.status(500).json({
      message: "Could not load recipe.",
    });
  }
});

// --------------------------------------------------
// REGISTER
// --------------------------------------------------

app.post("/api/auth/register", async (req, res) => {
  try {
    const name = String(req.body.name || "").trim();
    const email = String(req.body.email || "").trim().toLowerCase();
    const password = req.body.password;

    if (!name || !validEmail(email) || typeof password !== "string") {
      return res.status(400).json({
        message: "Enter a name, valid email, and password.",
      });
    }

    if (password.length < 8) {
      return res.status(400).json({
        message: "Password must contain at least 8 characters.",
      });
    }

    const [existing] = await pool.execute(
      "SELECT id FROM users WHERE email = ?",
      [email]
    );

    if (existing.length > 0) {
      return res.status(409).json({
        message: "This email is already registered.",
      });
    }

    const passwordHash = await bcrypt.hash(password, 12);

    const [result] = await pool.execute(
      `INSERT INTO users (name, email, password_hash)
       VALUES (?, ?, ?)`,
      [name, email, passwordHash]
    );

    const [rows] = await pool.execute(
      `SELECT id, name, email, avatar_url, created_at
       FROM users WHERE id = ?`,
      [result.insertId]
    );

    res.status(201).json({
      message: "Account created successfully.",
      user: publicUser(rows[0]),
    });
  } catch (error) {
    if (error.code === "ER_DUP_ENTRY") {
      return res.status(409).json({
        message: "This email is already registered.",
      });
    }

    console.error("Registration failed:", error.message);

    res.status(500).json({
      message: "Could not create account.",
    });
  }
});

// --------------------------------------------------
// LOGIN
// --------------------------------------------------

app.post("/api/auth/login", async (req, res) => {
  try {
    const email = String(req.body.email || "").trim().toLowerCase();
    const password = req.body.password;

    if (!email || typeof password !== "string") {
      return res.status(400).json({
        message: "Email and password are required.",
      });
    }

    const [rows] = await pool.execute(
      `SELECT id, name, email, password_hash,
              avatar_url, created_at
       FROM users WHERE email = ?`,
      [email]
    );

    if (
      rows.length === 0 ||
      !(await bcrypt.compare(password, rows[0].password_hash))
    ) {
      return res.status(401).json({
        message: "Incorrect email or password.",
      });
    }

    const user = rows[0];

    const token = createToken({
      id: user.id,
      email: user.email,
      role: "user",
    });

    res.json({
      message: "Login successful.",
      token,
      user: publicUser(user),
    });
  } catch (error) {
    console.error("Login failed:", error.message);

    res.status(500).json({
      message: "Could not log in.",
    });
  }
});

// --------------------------------------------------
// ADMIN LOGIN
// Configure ADMIN_USERNAME and ADMIN_PASSWORD in .env.
// --------------------------------------------------

app.post("/api/admin/login", async (req, res) => {
  try {
    const adminUsername = process.env.ADMIN_USERNAME;
    const adminPassword = process.env.ADMIN_PASSWORD;

    if (!adminUsername || !adminPassword || !process.env.JWT_SECRET) {
      return res.status(503).json({
        message: "Admin credentials are not configured on the server.",
      });
    }

    const username = String(req.body.username || "");
    const password = String(req.body.password || "");

    if (
      username !== adminUsername ||
      password !== adminPassword
    ) {
      return res.status(401).json({
        message: "Invalid administrator credentials.",
      });
    }

    const token = createToken({
      role: "admin",
      username: adminUsername,
    });

    res.json({
      message: "Administrator login successful.",
      token,
      admin: { username: adminUsername, role: "admin" },
    });
  } catch (error) {
    console.error("Admin login failed:", error.message);

    res.status(500).json({
      message: "Could not log in as administrator.",
    });
  }
});

// --------------------------------------------------
// USER PROFILE — USERS CAN UPDATE THEIR OWN PROFILE
// Editable fields: email, password, avatar_url.
// --------------------------------------------------

app.get("/api/profile", authenticateToken, async (req, res) => {
  try {
    if (req.user.role !== "user") {
      return res.status(403).json({
        message: "This endpoint is for regular users.",
      });
    }

    const [rows] = await pool.execute(
      `SELECT id, name, email, avatar_url, created_at
       FROM users WHERE id = ?`,
      [req.user.id]
    );

    if (rows.length === 0) {
      return res.status(404).json({
        message: "User not found.",
      });
    }

    res.json({ user: publicUser(rows[0]) });
  } catch (error) {
    console.error("Get profile failed:", error.message);

    res.status(500).json({
      message: "Could not load profile.",
    });
  }
});

app.put("/api/profile", authenticateToken, async (req, res) => {
  try {
    if (req.user.role !== "user") {
      return res.status(403).json({
        message: "This endpoint is for regular users.",
      });
    }

    const updates = [];
    const values = [];

    if (req.body.email !== undefined) {
      const email = String(req.body.email).trim().toLowerCase();

      if (!validEmail(email)) {
        return res.status(400).json({
          message: "Enter a valid email address.",
        });
      }

      updates.push("email = ?");
      values.push(email);
    }

    if (req.body.password !== undefined) {
      if (
        typeof req.body.password !== "string" ||
        req.body.password.length < 8
      ) {
        return res.status(400).json({
          message: "New password must contain at least 8 characters.",
        });
      }

      updates.push("password_hash = ?");
      values.push(await bcrypt.hash(req.body.password, 12));
    }

    if (req.body.avatar_url !== undefined) {
      const avatar = req.body.avatar_url;

      if (
        avatar !== null &&
        typeof avatar !== "string"
      ) {
        return res.status(400).json({
          message: "Invalid avatar URL.",
        });
      }

      updates.push("avatar_url = ?");
      values.push(avatar);
    }

    if (updates.length === 0) {
      return res.status(400).json({
        message: "Provide email, password, or avatar_url to update.",
      });
    }

    values.push(req.user.id);

    await pool.execute(
      `UPDATE users SET ${updates.join(", ")} WHERE id = ?`,
      values
    );

    const [rows] = await pool.execute(
      `SELECT id, name, email, avatar_url, created_at
       FROM users WHERE id = ?`,
      [req.user.id]
    );

    res.json({
      message: "Profile updated successfully.",
      user: publicUser(rows[0]),
    });
  } catch (error) {
    if (error.code === "ER_DUP_ENTRY") {
      return res.status(409).json({
        message: "That email address is already in use.",
      });
    }

    console.error("Update profile failed:", error.message);

    res.status(500).json({
      message: "Could not update profile.",
    });
  }
});

// --------------------------------------------------
// ADMIN USER MANAGEMENT
// All these routes require a valid admin token.
// --------------------------------------------------

app.get(
  "/api/users",
  authenticateToken,
  requireAdmin,
  async (req, res) => {
    try {
      const [users] = await pool.query(
        `SELECT id, name, email, avatar_url, created_at
         FROM users ORDER BY id DESC`
      );

      res.json({ users });
    } catch (error) {
      console.error("Get users failed:", error.message);

      res.status(500).json({
        message: "Could not load users.",
      });
    }
  }
);

app.post(
  "/api/users",
  authenticateToken,
  requireAdmin,
  async (req, res) => {
    try {
      const name = String(req.body.name || "").trim();
      const email = String(req.body.email || "").trim().toLowerCase();
      const password = req.body.password;

      if (!name || !validEmail(email) || typeof password !== "string") {
        return res.status(400).json({
          message: "Name, valid email, and password are required.",
        });
      }

      if (password.length < 8) {
        return res.status(400).json({
          message: "Password must contain at least 8 characters.",
        });
      }

      const passwordHash = await bcrypt.hash(password, 12);

      const [result] = await pool.execute(
        `INSERT INTO users (name, email, password_hash)
         VALUES (?, ?, ?)`,
        [name, email, passwordHash]
      );

      const [rows] = await pool.execute(
        `SELECT id, name, email, avatar_url, created_at
         FROM users WHERE id = ?`,
        [result.insertId]
      );

      res.status(201).json({
        message: "User created successfully.",
        user: publicUser(rows[0]),
      });
    } catch (error) {
      if (error.code === "ER_DUP_ENTRY") {
        return res.status(409).json({
          message: "That email address is already registered.",
        });
      }

      console.error("Create user failed:", error.message);

      res.status(500).json({
        message: "Could not create user.",
      });
    }
  }
);

app.put(
  "/api/users/:id",
  authenticateToken,
  requireAdmin,
  async (req, res) => {
    try {
      const id = Number(req.params.id);

      if (!Number.isInteger(id) || id < 1) {
        return res.status(400).json({
          message: "Invalid user ID.",
        });
      }

      const updates = [];
      const values = [];

      if (req.body.email !== undefined) {
        const email = String(req.body.email).trim().toLowerCase();

        if (!validEmail(email)) {
          return res.status(400).json({
            message: "Enter a valid email address.",
          });
        }

        updates.push("email = ?");
        values.push(email);
      }

      if (req.body.password !== undefined) {
        if (
          typeof req.body.password !== "string" ||
          req.body.password.length < 8
        ) {
          return res.status(400).json({
            message: "Password must contain at least 8 characters.",
          });
        }

        updates.push("password_hash = ?");
        values.push(await bcrypt.hash(req.body.password, 12));
      }

      if (req.body.avatar_url !== undefined) {
        if (
          req.body.avatar_url !== null &&
          typeof req.body.avatar_url !== "string"
        ) {
          return res.status(400).json({
            message: "Invalid avatar URL.",
          });
        }

        updates.push("avatar_url = ?");
        values.push(req.body.avatar_url);
      }

      if (updates.length === 0) {
        return res.status(400).json({
          message: "Provide email, password, or avatar_url to update.",
        });
      }

      values.push(id);

      const [result] = await pool.execute(
        `UPDATE users SET ${updates.join(", ")} WHERE id = ?`,
        values
      );

      if (result.affectedRows === 0) {
        const [existing] = await pool.execute(
          "SELECT id FROM users WHERE id = ?",
          [id]
        );

        if (existing.length === 0) {
          return res.status(404).json({
            message: "User not found.",
          });
        }
      }

      const [rows] = await pool.execute(
        `SELECT id, name, email, avatar_url, created_at
         FROM users WHERE id = ?`,
        [id]
      );

      res.json({
        message: "User updated successfully.",
        user: publicUser(rows[0]),
      });
    } catch (error) {
      if (error.code === "ER_DUP_ENTRY") {
        return res.status(409).json({
          message: "That email address is already in use.",
        });
      }

      console.error("Update user failed:", error.message);

      res.status(500).json({
        message: "Could not update user.",
      });
    }
  }
);

app.delete(
  "/api/users/:id",
  authenticateToken,
  requireAdmin,
  async (req, res) => {
    try {
      const id = Number(req.params.id);

      if (!Number.isInteger(id) || id < 1) {
        return res.status(400).json({
          message: "Invalid user ID.",
        });
      }

      const [result] = await pool.execute(
        "DELETE FROM users WHERE id = ?",
        [id]
      );

      if (result.affectedRows === 0) {
        return res.status(404).json({
          message: "User not found.",
        });
      }

      res.json({
        message: "User deleted successfully.",
      });
    } catch (error) {
      console.error("Delete user failed:", error.message);

      res.status(500).json({
        message: "Could not delete user.",
      });
    }
  }
);

// --------------------------------------------------
// FAVORITES
// Regular users can only access their own favorites.
// --------------------------------------------------

app.get(
  "/api/favorites/:userId",
  authenticateToken,
  async (req, res) => {
    try {
      const userId = Number(req.params.userId);

      if (
        req.user.role !== "user" ||
        !Number.isInteger(userId) ||
        userId !== Number(req.user.id)
      ) {
        return res.status(403).json({
          message: "You can only view your own favorites.",
        });
      }

      const [favorites] = await pool.execute(
        `SELECT r.id, r.name, r.category, r.image_url,
                r.preparation_minutes, r.difficulty,
                r.ingredients, r.instructions,
                f.created_at AS favorited_at
         FROM favorites f
         JOIN recipes r ON r.id = f.recipe_id
         WHERE f.user_id = ?
         ORDER BY f.created_at DESC`,
        [userId]
      );

      res.json(favorites);
    } catch (error) {
      console.error("Get favorites failed:", error.message);

      res.status(500).json({
        message: "Could not load favorites.",
      });
    }
  }
);

app.post(
  "/api/favorites",
  authenticateToken,
  async (req, res) => {
    try {
      const userId = Number(req.body.user_id);
      const recipeId = Number(req.body.recipe_id);

      if (
        req.user.role !== "user" ||
        !Number.isInteger(userId) ||
        userId !== Number(req.user.id)
      ) {
        return res.status(403).json({
          message: "You can only save favorites to your own account.",
        });
      }

      if (!Number.isInteger(recipeId) || recipeId < 1) {
        return res.status(400).json({
          message: "Invalid recipe ID.",
        });
      }

      await pool.execute(
        `INSERT INTO favorites (user_id, recipe_id)
         VALUES (?, ?)
         ON DUPLICATE KEY UPDATE created_at = created_at`,
        [userId, recipeId]
      );

      res.status(201).json({
        message: "Favorite saved.",
      });
    } catch (error) {
      if (error.code === "ER_NO_REFERENCED_ROW_2") {
        return res.status(404).json({
          message: "User or recipe not found.",
        });
      }

      console.error("Add favorite failed:", error.message);

      res.status(500).json({
        message: "Could not save favorite.",
      });
    }
  }
);

app.delete(
  "/api/favorites/:userId/:recipeId",
  authenticateToken,
  async (req, res) => {
    try {
      const userId = Number(req.params.userId);
      const recipeId = Number(req.params.recipeId);

      if (
        req.user.role !== "user" ||
        !Number.isInteger(userId) ||
        userId !== Number(req.user.id)
      ) {
        return res.status(403).json({
          message: "You can only remove your own favorites.",
        });
      }

      if (!Number.isInteger(recipeId) || recipeId < 1) {
        return res.status(400).json({
          message: "Invalid recipe ID.",
        });
      }

      await pool.execute(
        "DELETE FROM favorites WHERE user_id = ? AND recipe_id = ?",
        [userId, recipeId]
      );

      res.json({
        message: "Favorite removed.",
      });
    } catch (error) {
      console.error("Remove favorite failed:", error.message);

      res.status(500).json({
        message: "Could not remove favorite.",
      });
    }
  }
);

// --------------------------------------------------
// ERROR HANDLER
// --------------------------------------------------

app.use((err, req, res, next) => {
  console.error("Unexpected API error:", err.message);

  if (res.headersSent) {
    return next(err);
  }

  res.status(500).json({
    message: "An unexpected server error occurred.",
  });
});

// --------------------------------------------------
// START SERVER
// --------------------------------------------------

if (require.main === module) {
  app.listen(PORT, () => {
    console.log(`Dessert Recipe API running on port ${PORT}`);
  });
}

module.exports = app;
