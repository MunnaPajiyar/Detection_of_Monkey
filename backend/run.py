import os
from app import create_app
from app.extensions import db

app = create_app()


@app.cli.command("seed")
def seed():
    """Seed default roles, global settings and a super-admin account.

    Usage: flask --app run.py seed
    """
    from app.models import Role, Setting, User
    from app.models.role import ALL_ROLES, SUPER_ADMIN
    from app.models.settings import DEFAULT_GLOBAL_SETTINGS

    for name in ALL_ROLES:
        if not Role.query.filter_by(name=name).first():
            db.session.add(Role(name=name, description=f"{name.replace('_', ' ').title()} role"))
    db.session.commit()

    for key, value in DEFAULT_GLOBAL_SETTINGS.items():
        if not Setting.query.filter_by(farmer_id=None, key=key).first():
            db.session.add(Setting(farmer_id=None, key=key, value=value))
    db.session.commit()

    admin_username = os.getenv("SEED_SUPERADMIN_USERNAME", "superadmin")
    if not User.query.filter_by(username=admin_username).first():
        role = Role.query.filter_by(name=SUPER_ADMIN).first()
        admin = User(
            role_id=role.id,
            full_name="System Super Admin",
            username=admin_username,
            email=os.getenv("SEED_SUPERADMIN_EMAIL", "admin@monkeydetection.local"),
            phone_number=os.getenv("SEED_SUPERADMIN_PHONE"),
            status="active",
        )
        admin.set_password(os.getenv("SEED_SUPERADMIN_PASSWORD", "ChangeMe@123"))
        db.session.add(admin)
        db.session.commit()
        print(f"Created super admin '{admin_username}'. CHANGE THE DEFAULT PASSWORD IMMEDIATELY.")
    else:
        print("Super admin already exists, skipping.")

    print("Seed complete.")


if __name__ == "__main__":
    app.run(host=os.getenv("HOST", "0.0.0.0"), port=int(os.getenv("PORT", 5000)), debug=False)
