import sys
import os
import tempfile
import unittest

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), '../../tools/render-squid-config')))
import render

class TestRenderConfig(unittest.TestCase):
    def setUp(self):
        self.test_dir = tempfile.TemporaryDirectory()
        self.template_path = os.path.join(self.test_dir.name, "template.conf")
        with open(self.template_path, 'w') as f:
            f.write("PORT={{ ACL_PORTS }}\nDEST={{ ACL_DESTINATIONS }}\nRULES={{ ACL_RULES }}")
            
        self.ports_dir = os.path.join(self.test_dir.name, "ports")
        os.makedirs(self.ports_dir)
        with open(os.path.join(self.ports_dir, "allowed.txt"), "w") as f:
            f.write("443\n80\n")

        self.dest_dir = os.path.join(self.test_dir.name, "destinations")
        os.makedirs(self.dest_dir)
        with open(os.path.join(self.dest_dir, "repos.txt"), "w") as f:
            f.write(".ubuntu.com\n")

        self.allow_dir = os.path.join(self.test_dir.name, "allow")
        os.makedirs(self.allow_dir)
        with open(os.path.join(self.allow_dir, "10-allow.conf"), "w") as f:
            f.write("http_access allow dest_repos\n")

        self.deny_dir = os.path.join(self.test_dir.name, "deny")
        os.makedirs(self.deny_dir)
        with open(os.path.join(self.deny_dir, "99-deny.conf"), "w") as f:
            f.write("http_access deny all\n")

        self.output_path = os.path.join(self.test_dir.name, "output.conf")

    def tearDown(self):
        self.test_dir.cleanup()

    def test_render_integration(self):
        class Args:
            template = self.template_path
            ports_dir = self.ports_dir
            dest_dir = self.dest_dir
            allow_dir = self.allow_dir
            deny_dir = self.deny_dir
            output = self.output_path

        import argparse
        # Monkey patch argparse to return our args
        original_parse_args = argparse.ArgumentParser.parse_args
        argparse.ArgumentParser.parse_args = lambda self: Args()
        
        try:
            render.main()
            with open(self.output_path, "r") as f:
                content = f.read()
            self.assertIn("acl Safe_ports port 443", content)
            self.assertIn("acl dest_repos dstdomain \".ubuntu.com\"", content)
            self.assertIn("http_access allow dest_repos", content)
            self.assertIn("http_access deny all", content)
        finally:
            argparse.ArgumentParser.parse_args = original_parse_args

if __name__ == '__main__':
    unittest.main()
