from flask import Flask, jsonify
from flask_cors import CORS
from flask_jwt_extended import JWTManager
from datetime import timedelta
from db import init_db

from auth import bp as auth_bp
from profile import bp as profile_bp
from emotion import bp as emotion_bp
from history import bp as history_bp
from insights import bp as insights_bp


def create_app():
    app = Flask(__name__)
    app.config['JSON_SORT_KEYS'] = False
    app.config['JWT_SECRET_KEY'] = 'change-me-in-prod'
    app.config['JWT_ACCESS_TOKEN_EXPIRES'] = timedelta(days=7)

    CORS(app, resources={r"/*": {"origins": "*"}})
    JWTManager(app)

    init_db()

    @app.get('/')
    def root():
        return jsonify({
            'message': 'Emotion Detection AI Backend',
            'version': '1.0.0',
            'endpoints': {
                'ping': '/ping',
                'auth': '/auth/signup, /auth/login',
                'profile': '/profile',
                'analyze': '/analyze',
                'history': '/history',
                'insights': '/insights'
            }
        })

    @app.get('/ping')
    def ping():
        return jsonify({'status': 'ok'})

    app.register_blueprint(auth_bp)
    app.register_blueprint(profile_bp)
    app.register_blueprint(emotion_bp)
    app.register_blueprint(history_bp)
    app.register_blueprint(insights_bp)

    @app.errorhandler(400)
    def bad_request(e):
        return jsonify({'error': 'bad_request', 'detail': str(e)}), 400

    @app.errorhandler(404)
    def not_found(e):
        return jsonify({'error': 'not_found'}), 404

    @app.errorhandler(500)
    def server_error(e):
        return jsonify({'error': 'server_error'}), 500

    return app


if __name__ == '__main__':
    app = create_app()
    app.run(host='127.0.0.1', port=5000, debug=True)


