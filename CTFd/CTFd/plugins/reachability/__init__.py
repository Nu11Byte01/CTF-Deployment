from .routes import reachability

def load(app):
    app.register_blueprint(reachability)