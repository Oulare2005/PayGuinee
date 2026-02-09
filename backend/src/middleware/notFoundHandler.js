/**
 * 404 Not Found Handler
 */

const notFoundHandler = (req, res) => {
  res.status(404).json({
    success: false,
    error: {
      message: `Route ${req.method} ${req.originalUrl} non trouvee`,
    },
  });
};

module.exports = { notFoundHandler };
