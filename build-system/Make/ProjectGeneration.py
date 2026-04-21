import json
import os
import stat
import shutil

from BuildEnvironment import is_apple_silicon, call_executable, BuildEnvironment


def remove_directory(path):
    if os.path.isdir(path):
        shutil.rmtree(path)


def ensure_user_writable(path):
    if os.path.islink(path):
        return

    current_mode = os.stat(path).st_mode
    os.chmod(path, current_mode | stat.S_IWUSR)


def ensure_tree_user_writable(path):
    ensure_user_writable(path)

    for root, dirs, files in os.walk(path):
        ensure_user_writable(root)

        for directory in dirs:
            ensure_user_writable(os.path.join(root, directory))

        for file_name in files:
            ensure_user_writable(os.path.join(root, file_name))

def generate_xcodeproj(build_environment: BuildEnvironment, disable_extensions, notification_extensions_only, disable_provisioning_profiles, include_release, generate_dsym, bazel_app_arguments, target_name):
    if '/' in target_name:
        app_target_spec = target_name.split('/')[0] + '/' + target_name.split('/')[1] + ':' + target_name.split('/')[1]
        app_target = target_name
        app_target_clean = app_target.replace('/', '_')
    else:
        app_target_spec = '{target}:{target}'.format(target=target_name)
        app_target = target_name
        app_target_clean = app_target.replace('/', '_')

    bazel_generate_arguments = [build_environment.bazel_path]

    bazel_generate_arguments += ['run', '//{}_xcodeproj'.format(app_target_spec)]

    if target_name == 'Telegram':
        if disable_extensions:
            bazel_generate_arguments += ['--//{}:disableExtensions'.format(app_target)]
        elif notification_extensions_only:
            bazel_generate_arguments += ['--//{}:notificationExtensionsOnly'.format(app_target)]
        bazel_generate_arguments += ['--//{}:disableStripping'.format(app_target)]

    project_bazel_arguments = []
    for argument in bazel_app_arguments:
        project_bazel_arguments.append(argument)

    if target_name == 'Telegram':
        if disable_extensions:
            project_bazel_arguments += ['--//{}:disableExtensions'.format(app_target)]
        elif notification_extensions_only:
            project_bazel_arguments += ['--//{}:notificationExtensionsOnly'.format(app_target)]
        project_bazel_arguments += ['--//{}:disableStripping'.format(app_target)]

    project_bazel_arguments += ['--features=-swift.debug_prefix_map']
    project_bazel_arguments += ['--features=swift.emit_swiftsourceinfo']
    
    xcodeproj_bazelrc = os.path.join(build_environment.base_path, 'xcodeproj.bazelrc')
    if os.path.isfile(xcodeproj_bazelrc):
        os.unlink(xcodeproj_bazelrc)
    with open(xcodeproj_bazelrc, 'w') as file:
        for argument in project_bazel_arguments:
            file.write('build ' + argument + '\n')

    call_executable(bazel_generate_arguments)

    xcodeproj_path = '{}.xcodeproj'.format(app_target_spec.replace(':', '/'))
    ensure_tree_user_writable(xcodeproj_path)
    return xcodeproj_path


def generate(build_environment: BuildEnvironment, disable_extensions, notification_extensions_only, disable_provisioning_profiles, include_release, generate_dsym, bazel_app_arguments, target_name) -> str:
    return generate_xcodeproj(build_environment, disable_extensions, notification_extensions_only, disable_provisioning_profiles, include_release, generate_dsym, bazel_app_arguments, target_name)
